import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { ApiError } from '../services/ApiClient';

export async function savePostcard(ui: UIContext, elementId: string): Promise<boolean> {
  try {
    const context = ui.getHostContext() as common.UIAbilityContext;
    const snapshot = await ui.getComponentSnapshot().get(elementId, { scale: 2, waitUntilRenderFinished: true });
    const encoder = image.createImagePacker();
    let png: ArrayBuffer;
    try {
      png = await encoder.packToData(snapshot, { format: 'image/png', quality: 100 });
    } finally {
      await encoder.release();
      await snapshot.release();
    }
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = ['my-charity-cabin.png'];
    const destination = await new picker.DocumentViewPicker(context).save(options);
    if (destination.length === 0) {
      return false;
    }
    const file = fileIo.openSync(destination[0], fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    try {
      let offset = 0;
      while (offset < png.byteLength) {
        const written = fileIo.writeSync(file.fd, png.slice(offset));
        if (written <= 0) {
          throw new Error('File write did not complete');
        }
        offset += written;
      }
    } finally {
      fileIo.closeSync(file);
    }
    return true;
  } catch (_) {
    throw new ApiError(0, 'cannot_save', 'Could not save the postcard. Try another location or copy the summary.');
  }
}

export async function copyPostcardSummary(text: string): Promise<void> {
  try {
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    const property = data.getProperty();
    property.shareOption = pasteboard.ShareOption.LOCALDEVICE;
    data.setProperty(property);
    await pasteboard.getSystemPasteboard().setData(data);
  } catch (_) {
    throw new ApiError(0, 'cannot_copy', 'Could not copy the postcard summary.');
  }
}
