import { Context, Want } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { formBindingData, FormExtensionAbility, formInfo, formProvider } from '@kit.FormKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { addFormId, removeFormId } from '../platform/WidgetStore';
import { readStatsFile } from '../platform/WidgetStats';

const DOMAIN: number = 0x0000;
const TAG: string = 'CabinForm';

interface FormData {
  hasCabin: string;
  statsKey?: string;
  formImages?: Record<string, number>;
}

interface ImageBinding {
  binding: formBindingData.FormBindingData;
  fds: number[];
}

function imagePath(context: Context, stats: boolean): string {
  return context.filesDir + (stats ? '/cabin-stats-widget.png' : '/cabin-widget.png');
}

function openImage(context: Context): ImageBinding | undefined {
  const fds: number[] = [];
  try {
    const cabin = fileIo.openSync(imagePath(context, false), fileIo.OpenMode.READ_ONLY);
    fds.push(cabin.fd);
    let statsFd = cabin.fd;
    try {
      const statsFile = fileIo.openSync(imagePath(context, true), fileIo.OpenMode.READ_ONLY);
      fds.push(statsFile.fd);
      statsFd = statsFile.fd;
    } catch (_) {
      // Fall back to the image-only picture.
    }
    const stats = readStatsFile(context);
    const key = 'stats' + stats.updatedAt;
    const images: Record<string, number> = {};
    images['cabin'] = cabin.fd;
    images[key] = statsFd;
    const data: FormData = { hasCabin: '1', statsKey: key, formImages: images };
    return { binding: formBindingData.createFormBindingData(data), fds: fds };
  } catch (error) {
    hilog.warn(DOMAIN, TAG, 'image open failed: %{public}s', JSON.stringify(error));
    for (let index = 0; index < fds.length; index++) {
      try {
        fileIo.closeSync(fds[index]);
      } catch (_) {
        // Ignore cleanup failure.
      }
    }
    return undefined;
  }
}

function emptyBinding(): formBindingData.FormBindingData {
  return formBindingData.createFormBindingData({ hasCabin: '0' });
}

export default class CabinFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    const formId = want.parameters?.[formInfo.FormParam.IDENTITY_KEY];
    if (typeof formId === 'string') {
      void addFormId(this.context, formId);
    }
    const opened = openImage(this.context);
    if (opened) {
      return opened.binding;
    }
    return emptyBinding();
  }

  onUpdateForm(formId: string, wantParams?: Record<string, Object>): void {
    const opened = openImage(this.context);
    if (!opened) {
      formProvider.updateForm(formId, emptyBinding()).catch((error: Error) => {
        hilog.warn(DOMAIN, TAG, 'empty updateForm failed: %{public}s', JSON.stringify(error));
      });
      return;
    }
    formProvider.updateForm(formId, opened.binding)
      .catch((error: Error) => {
        hilog.warn(DOMAIN, TAG, 'updateForm failed: %{public}s', JSON.stringify(error));
      })
      .finally(() => {
        for (let index = 0; index < opened.fds.length; index++) {
          try {
            fileIo.closeSync(opened.fds[index]);
          } catch (_) {
            // The form service may have closed the descriptor.
          }
        }
      });
  }

  onFormEvent(formId: string, message: string): void {
    hilog.info(DOMAIN, TAG, 'form event: %{public}s', message);
    this.onUpdateForm(formId);
  }

  onRemoveForm(formId: string): void {
    void removeFormId(this.context, formId);
  }

  onAcquireFormState(want: Want): formInfo.FormState {
    return formInfo.FormState.READY;
  }
}
