import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { display, LengthMetricsUnit } from '@kit.ArkUI';
import { wallpaper } from '@kit.BasicServicesKit';
import { fileIo, fileUri } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { http } from '@kit.NetworkKit';
import { Box, RoomLayer, VinylArt } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';
import { cabinLayers, CABIN_WIDTH, CABIN_HEIGHT } from '../ui/CabinScene';
import { Theme } from '../ui/Theme';

const HOME = wallpaper.WallpaperType.WALLPAPER_SYSTEM;
const PREFERENCE_NAME: string = 'charity_cabin_wallpaper';
const WALLPAPER_CAPABILITY: string = 'SystemCapability.MiscServices.Wallpaper';
let updating: boolean = false;

interface WallpaperSync {
  owner: string;
  id: number;
  art: string;
}

function settings(context: common.UIAbilityContext): preferences.Preferences {
  return preferences.getPreferencesSync(context, { name: PREFERENCE_NAME });
}

function currentSync(store: preferences.Preferences): WallpaperSync | undefined {
  const value = store.getSync('active', '') as string;
  return value ? JSON.parse(value) as WallpaperSync : undefined;
}

function artKey(layers: RoomLayer[]): string {
  return JSON.stringify(layers.map((layer: RoomLayer) => [layer.id, layer.url, layer.box,
    layer.vinyl?.id ?? '']));
}

async function wallpaperId(): Promise<number> {
  try {
    return await wallpaper.getId(HOME);
  } catch (_) {
    return -1;
  }
}

async function drawSprite(canvas: OffscreenCanvasRenderingContext2D, bytes: ArrayBuffer, box: Box): Promise<void> {
  const source = image.createImageSource(bytes);
  try {
    const sprite = await source.createPixelMap();
    try {
      canvas.drawImage(sprite, box.x, box.y, box.w, box.h);
    } finally {
      await sprite.release();
    }
  } finally {
    await source.release();
  }
}

async function readMedia(api: ApiClient, path: string): Promise<ArrayBuffer> {
  const url = api.media(path);
  if (!url) {
    throw new Error('Cabin media path is invalid.');
  }
  const request = http.createHttp();
  try {
    const reply = await request.request(url, {
      expectDataType: http.HttpDataType.ARRAY_BUFFER, usingProxy: false,
      maxRedirects: 0, connectTimeout: 6000, readTimeout: 9000
    });
    if (reply.responseCode !== 200 || !(reply.result instanceof ArrayBuffer)) {
      throw new Error('Cabin artwork could not load.');
    }
    return reply.result;
  } finally {
    request.destroy();
  }
}

function drawVinyl(canvas: OffscreenCanvasRenderingContext2D, vinyl: VinylArt): void {
  canvas.beginPath();
  canvas.ellipse(232.5, 1171, 49, 24.5, 0, 0, 2 * Math.PI);
  canvas.fillStyle = '#43312D';
  canvas.fill();
  canvas.beginPath();
  canvas.ellipse(232.5, 1171, 21, 11, 0, 0, 2 * Math.PI);
  canvas.fillStyle = vinyl.color;
  canvas.fill();
}

export async function renderCabinWallpaper(context: common.UIAbilityContext, api: ApiClient,
  layers: RoomLayer[]): Promise<image.PixelMap> {
  const screen = display.getDefaultDisplaySync();
  const shortSide = Math.min(screen.width, screen.height);
  const longSide = Math.max(screen.width, screen.height);
  const width = Math.min(1280, shortSide);
  const height = Math.round(width * longSide / shortSide);
  const canvas = new OffscreenCanvasRenderingContext2D(width, height, new RenderingContextSettings(true),
    LengthMetricsUnit.PX);
  const fit = 0.84 * Math.min(width / CABIN_WIDTH, height / CABIN_HEIGHT);
  canvas.fillStyle = Theme.cream;
  canvas.fillRect(0, 0, width, height);
  canvas.save();
  canvas.translate((width - CABIN_WIDTH * fit) / 2, (height - CABIN_HEIGHT * fit) / 2);
  canvas.scale(fit, fit);
  const room = await context.resourceManager.getRawFileContent('room.webp');
  await drawSprite(canvas, room.buffer as ArrayBuffer, { x: 0, y: 0, w: CABIN_WIDTH, h: CABIN_HEIGHT });

  const sprites = cabinLayers(layers);
  const artwork = await Promise.all(sprites.map(async (layer: RoomLayer) => {
    if (layer.id === 'mochi') {
      return (await context.resourceManager.getRawFileContent(layer.url)).buffer as ArrayBuffer;
    }
    return await readMedia(api, layer.url);
  }));
  for (let i = 0; i < sprites.length; i++) {
    await drawSprite(canvas, artwork[i], sprites[i].box);
    const vinyl = sprites[i].vinyl;
    if (vinyl) {
      drawVinyl(canvas, vinyl);
    }
  }
  canvas.restore();
  return canvas.getPixelMap(0, 0, width, height);
}

export async function wallpaperSyncEnabled(context: common.UIAbilityContext, owner: string): Promise<boolean> {
  try {
    const state = currentSync(settings(context));
    return state !== undefined && state.owner === owner && state.id === await wallpaperId();
  } catch (_) {
    return false;
  }
}

export async function disableWallpaperSync(context: common.UIAbilityContext): Promise<void> {
  const store = settings(context);
  store.putSync('active', '');
  await store.flush();
}

export async function installCabinWallpaper(context: common.UIAbilityContext, owner: string,
  layers: RoomLayer[], pixelMap: image.PixelMap): Promise<'sync' | 'applied' | 'unavailable'> {
  if (updating || !canIUse(WALLPAPER_CAPABILITY)) {
    return 'unavailable';
  }
  updating = true;
  try {
    try {
      await wallpaper.setWallpaper(pixelMap, HOME);
    } catch (_) {
      return 'unavailable';
    }
    try {
      const id = await wallpaperId();
      if (id >= 0) {
        const store = settings(context);
        const value: WallpaperSync = { owner: owner, id: id, art: artKey(layers) };
        store.putSync('active', JSON.stringify(value));
        await store.flush();
        return 'sync';
      }
    } catch (_) {
      // The phone may accept a one-time wallpaper without exposing its ID for safe updates.
    }
    return 'applied';
  } finally {
    updating = false;
  }
}

export async function refreshCabinWallpaper(context: common.UIAbilityContext, api: ApiClient,
  owner: string, layers: RoomLayer[]): Promise<void> {
  if (!owner || updating || !canIUse(WALLPAPER_CAPABILITY)) {
    return;
  }
  updating = true;
  let bitmap: image.PixelMap | undefined;
  try {
    const store = settings(context);
    const value = store.getSync('active', '') as string;
    const state = currentSync(store);
    if (!state || state.owner !== owner || state.art === artKey(layers) || state.id !== await wallpaperId()) {
      return;
    }
    bitmap = await renderCabinWallpaper(context, api, layers);
    if (value !== store.getSync('active', '') || state.id !== await wallpaperId()) {
      return;
    }
    await wallpaper.setWallpaper(bitmap, HOME);
    const refreshedId = await wallpaperId();
    if (value === store.getSync('active', '')) {
      const next: WallpaperSync = { owner: owner, id: refreshedId, art: artKey(layers) };
      store.putSync('active', refreshedId < 0 ? '' : JSON.stringify(next));
      await store.flush();
    }
  } catch (_) {
    // Temporary network or OS failures leave the previous wallpaper in place.
  } finally {
    updating = false;
    await bitmap?.release().catch(() => {});
  }
}

export async function saveCabinWallpaper(context: common.UIAbilityContext, pixelMap: image.PixelMap): Promise<boolean> {
  const staging = context.cacheDir + '/charity-cabin-wallpaper-' + Date.now() + '.jpeg';
  const encoder = image.createImagePacker();
  try {
    const bytes = await encoder.packToData(pixelMap, { format: 'image/jpeg', quality: 94 });
    const file = fileIo.openSync(staging, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
    try {
      let offset = 0;
      while (offset < bytes.byteLength) {
        const written = fileIo.writeSync(file.fd, bytes.slice(offset));
        if (written <= 0) {
          throw new Error('Could not prepare the wallpaper image.');
        }
        offset += written;
      }
    } finally {
      fileIo.closeSync(file);
    }
    const helper = photoAccessHelper.getPhotoAccessHelper(context);
    const destinations = await helper.showAssetsCreationDialog([fileUri.getUriFromPath(staging)], [{
      title: 'My Charity Cabin', fileNameExtension: 'jpeg', photoType: photoAccessHelper.PhotoType.IMAGE
    }]);
    if (destinations.length === 0) {
      return false;
    }
    const source = await fileIo.open(staging, fileIo.OpenMode.READ_ONLY);
    try {
      const destination = await fileIo.open(destinations[0], fileIo.OpenMode.WRITE_ONLY);
      try {
        await fileIo.copyFile(source.fd, destination.fd);
      } finally {
        await fileIo.close(destination);
      }
    } finally {
      await fileIo.close(source);
    }
    return true;
  } finally {
    await encoder.release();
    try {
      fileIo.unlinkSync(staging);
    } catch (_) {
      // The staging file may never have been created.
    }
  }
}
