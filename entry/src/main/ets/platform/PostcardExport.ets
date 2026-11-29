import { common, Want, wantConstant } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo, fileUri, picker } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ApiError } from '../services/ApiClient';

const POSTCARD_FILENAME: string = 'my-charity-cabin.png';
const PNG_TYPE: string = 'image/png';

async function showHarmonyShare(context: common.UIAbilityContext, uri: string): Promise<boolean> {
  if (!canIUse('SystemCapability.Collaboration.SystemShare')) {
    return false;
  }
  try {
    // Huawei exposes this system module on the handset. The Oniro SDK does not include Share Kit.
    const kit: ESObject = loadNativeModule('@hms.collaboration.systemShare');
    const data: ESObject = new kit.SharedData({ utd: 'general.png', uri: uri, title: 'Charity Cabin postcard' });
    const controller: ESObject = new kit.ShareController(data);
    await controller.show(context, { previewMode: kit.SharePreviewMode.DETAIL, selectionMode: kit.SelectionMode.SINGLE });
    hilog.info(0, 'CharityCabinShare', 'Opened the HarmonyOS system share panel');
    return true;
  } catch (error) {
    hilog.warn(0, 'CharityCabinShare', 'Share Kit unavailable: %{public}d', (error as BusinessError).code ?? 0);
    return false;
  }
}

async function renderPostcard(ui: UIContext, elementId: string): Promise<ArrayBuffer> {
  const snapshot = await ui.getComponentSnapshot().get(elementId, { scale: 2, waitUntilRenderFinished: true });
  const encoder = image.createImagePacker();
  try {
    return await encoder.packToData(snapshot, { format: PNG_TYPE, quality: 100 });
  } finally {
    await encoder.release();
    await snapshot.release();
  }
}

function writePng(path: string, png: ArrayBuffer, mode: number): void {
  const file = fileIo.openSync(path, mode);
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
    fileIo.closeSync(file.fd);
  }
}

export async function sharePostcard(ui: UIContext, elementId: string): Promise<void> {
  try {
    const context = ui.getHostContext() as common.UIAbilityContext;
    const png = await renderPostcard(ui, elementId);
    const path = context.cacheDir + '/charity-cabin-' + Date.now() + '.png';
    writePng(path, png, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
    const uri = fileUri.getUriFromPath(path);
    if (await showHarmonyShare(context, uri)) {
      return;
    }
    const postcard: Want = {
      action: 'ohos.want.action.sendData',
      type: PNG_TYPE,
      uri: uri,
      flags: wantConstant.Flags.FLAG_AUTH_READ_URI_PERMISSION,
      parameters: { 'ability.params.stream': [uri] }
    };
    const chooser: Want = {
      action: 'ohos.want.action.select',
      parameters: {
        'ability.picker.type': PNG_TYPE,
        'ability.picker.fileNames': [POSTCARD_FILENAME],
        'ability.picker.fileSizes': [png.byteLength],
        'ability.want.params.INTENT': postcard
      }
    };
    await context.startAbility(chooser);
    hilog.info(0, 'CharityCabinShare', 'Opened the system share chooser');
  } catch (error) {
    hilog.warn(0, 'CharityCabinShare', 'System share chooser unavailable: %{public}d', (error as BusinessError).code ?? 0);
    throw new ApiError(0, 'cannot_share', 'Could not open system sharing. You can still save the postcard.');
  }
}

export async function savePostcard(ui: UIContext, elementId: string): Promise<boolean> {
  try {
    const context = ui.getHostContext() as common.UIAbilityContext;
    const png = await renderPostcard(ui, elementId);
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [POSTCARD_FILENAME];
    const destination = await new picker.DocumentViewPicker(context).save(options);
    if (destination.length === 0) {
      return false;
    }
    writePng(destination[0], png, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    return true;
  } catch (_) {
    throw new ApiError(0, 'cannot_save', 'Could not save the postcard. Try another location.');
  }
}
