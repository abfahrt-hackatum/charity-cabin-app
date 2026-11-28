import { common } from '@kit.AbilityKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { http } from '@kit.NetworkKit';
import { Box } from '../models/Donor';
import { STUDIO_ROOM_HEIGHT, STUDIO_ROOM_WIDTH } from '../models/Studio';

const MAX_UPLOAD_BYTES: number = 4 * 1024 * 1024;

export interface StudioFile {
  name: string;
  mime: string;
  data: ArrayBuffer;
  uri: string;
}

export interface StudioLayerUpload {
  file: StudioFile;
  box: Box;
  pixelMap: image.PixelMap;
}

class StudioMediaError extends Error {}

export async function chooseStudioFile(
  context: common.UIAbilityContext, suffixes: string[]
): Promise<StudioFile | null> {
  const options = new picker.DocumentSelectOptions();
  options.maxSelectNumber = 1;
  options.fileSuffixFilters = ['Images|' + suffixes.join(',')];
  const selected = await new picker.DocumentViewPicker(context).select(options);
  if (selected.length === 0) {
    return null;
  }
  const uri = selected[0];
  try {
    const file = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
    try {
      const stat = await fileIo.stat(file.fd);
      if (stat.size <= 0 || stat.size > MAX_UPLOAD_BYTES) {
        throw new StudioMediaError('Choose a nonempty image up to 4 MB.');
      }
      const name = file.name;
      const dot = name.lastIndexOf('.');
      const extension = dot < 0 ? '' : name.substring(dot).toLowerCase();
      if (!suffixes.includes(extension)) {
        throw new StudioMediaError('Choose an image in one of the listed formats.');
      }
      const data = new ArrayBuffer(stat.size);
      const bytes = new Uint8Array(data);
      let received = 0;
      while (received < bytes.length) {
        const chunk = new ArrayBuffer(Math.min(65536, bytes.length - received));
        const length = await fileIo.read(file.fd, chunk);
        if (length <= 0) {
          throw new StudioMediaError('The selected image could not be read completely.');
        }
        bytes.set(new Uint8Array(chunk, 0, length), received);
        received += length;
      }
      const mime = validateFileType(bytes, extension);
      return { name, mime, data, uri };
    } finally {
      await fileIo.close(file);
    }
  } catch (error) {
    throw describeMediaError(error as Error, 'Could not read the selected image. Choose another file and try again.');
  }
}

function validateFileType(bytes: Uint8Array, extension: string): string {
  if (extension === '.svg') {
    // SVG uploads are rasterized locally before submission.
    return 'image/svg+xml';
  }
  if (extension === '.png' && bytes.length > 8 && bytes[0] === 137 &&
    bytes[1] === 80 && bytes[2] === 78 && bytes[3] === 71 &&
    bytes[4] === 13 && bytes[5] === 10 && bytes[6] === 26 && bytes[7] === 10) {
    return 'image/png';
  }
  if ((extension === '.jpg' || extension === '.jpeg') && bytes.length > 3 &&
    bytes[0] === 255 && bytes[1] === 216 && bytes[2] === 255) {
    return 'image/jpeg';
  }
  if (extension === '.webp' && bytes.length > 12 && bytes[0] === 82 && bytes[1] === 73 &&
    bytes[2] === 70 && bytes[3] === 70 && bytes[8] === 87 && bytes[9] === 69 &&
    bytes[10] === 66 && bytes[11] === 80) {
    return 'image/webp';
  }
  throw new StudioMediaError('The image contents do not match its file extension.');
}

function artBounds(pixels: Uint8Array, stride: number, width: number, height: number): Box {
  let x0 = width;
  let y0 = height;
  let x1 = -1;
  let y1 = -1;
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      if (pixels[y * stride + x * 4 + 3] > 8) {
        x0 = Math.min(x0, x);
        y0 = Math.min(y0, y);
        x1 = Math.max(x1, x);
        y1 = y;
      }
    }
  }
  if (x1 < 0) {
    throw new StudioMediaError('The layer needs visible artwork on a transparent background.');
  }
  return { x: x0, y: y0, w: x1 - x0 + 1, h: y1 - y0 + 1 };
}

export async function cropStudioLayer(file: StudioFile): Promise<StudioLayerUpload> {
  try {
    const source = image.createImageSource(file.data);
    try {
      const info = await source.getImageInfo();
      const aspect = info.size.width / info.size.height;
      if (!Number.isFinite(aspect) ||
        Math.abs(aspect / (STUDIO_ROOM_WIDTH / STUDIO_ROOM_HEIGHT) - 1) > 0.02) {
        throw new StudioMediaError('Choose a room layer with the proportions of the 1798 × 1876 room canvas.');
      }
      const options: image.DecodingOptions = {
        desiredSize: { width: STUDIO_ROOM_WIDTH, height: STUDIO_ROOM_HEIGHT },
        desiredPixelFormat: image.PixelMapFormat.RGBA_8888,
        editable: true
      };
      const pixels = await source.createPixelMapUsingAllocator(options, image.AllocatorType.SHARE_MEMORY);
      try {
        const decoded = await pixels.getImageInfo();
        if (decoded.size.width !== STUDIO_ROOM_WIDTH || decoded.size.height !== STUDIO_ROOM_HEIGHT) {
          throw new StudioMediaError('This image could not be resized to the room canvas.');
        }
        const stride = pixels.getBytesNumberPerRow();
        const raw = new ArrayBuffer(pixels.getPixelBytesNumber());
        await pixels.readPixelsToBuffer(raw);
        const box = artBounds(new Uint8Array(raw), stride, decoded.size.width, decoded.size.height);
        await pixels.crop({ x: box.x, y: box.y, size: { width: box.w, height: box.h } });
        const encoded = await packStudioPng(pixels);
        const cropped: StudioFile = { name: file.name, mime: 'image/png', data: encoded, uri: '' };
        return { file: cropped, box, pixelMap: pixels };
      } catch (error) {
        await pixels.release();
        throw error as Error;
      }
    } finally {
      await source.release();
    }
  } catch (error) {
    throw describeMediaError(error as Error, 'Could not read this artwork. Try another transparent PNG or SVG.');
  }
}

export async function prepareStudioThumbnail(file: StudioFile): Promise<StudioFile> {
  if (file.mime !== 'image/svg+xml') {
    return file;
  }
  try {
    const source = image.createImageSource(file.data);
    try {
      const info = await source.getImageInfo();
      const scale = 512 / Math.max(info.size.width, info.size.height);
      const size: image.Size = {
        width: Math.max(1, Math.round(info.size.width * scale)),
        height: Math.max(1, Math.round(info.size.height * scale))
      };
      const pixels = await source.createPixelMapUsingAllocator(
        { desiredSize: size }, image.AllocatorType.SHARE_MEMORY);
      try {
        return { name: file.name, mime: 'image/png', data: await packStudioPng(pixels), uri: file.uri };
      } finally {
        await pixels.release();
      }
    } finally {
      await source.release();
    }
  } catch (error) {
    throw describeMediaError(error as Error, 'Could not convert the thumbnail. Try a PNG or WebP.');
  }
}

async function packStudioPng(pixels: image.PixelMap): Promise<ArrayBuffer> {
  let packer: image.ImagePacker | null = null;
  try {
    packer = image.createImagePacker();
    const encoded = await packer.packToData(pixels, { format: 'image/png', quality: 100 });
    if (encoded.byteLength > MAX_UPLOAD_BYTES) {
      throw new StudioMediaError('The encoded image exceeds the 4 MB upload limit.');
    }
    return encoded;
  } catch (error) {
    throw describeMediaError(error as Error, 'This artwork could not be encoded as a PNG.');
  } finally {
    if (packer !== null) {
      await packer.release();
    }
  }
}

function describeMediaError(cause: Error, fallback: string): StudioMediaError {
  return cause instanceof StudioMediaError ? cause : new StudioMediaError(fallback);
}

export function studioField(name: string, data: string): http.MultiFormData {
  return { name, data, contentType: 'text/plain' };
}

export function studioUpload(name: string, file: StudioFile): http.MultiFormData {
  let extension = 'png';
  if (file.mime === 'image/jpeg') {
    extension = 'jpg';
  } else if (file.mime === 'image/webp') {
    extension = 'webp';
  }
  return { name, data: file.data, contentType: file.mime, remoteFileName: name + '.' + extension };
}
