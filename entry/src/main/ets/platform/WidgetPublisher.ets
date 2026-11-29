import { common, Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { formBindingData, formProvider } from '@kit.FormKit';
import { RoomLayer } from '../models/Donor';
import { ApiClient } from '../services/ApiClient';
import { writeCabinWidgetPng } from './CabinWallpaper';
import { formIds } from './WidgetStore';
import { emptyStats, WidgetStats, writeStatsFile } from './WidgetStats';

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

function openImage(context: Context, stats: WidgetStats): ImageBinding | undefined {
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
    const key = 'stats' + stats.updatedAt;
    const images: Record<string, number> = {};
    images['cabin'] = cabin.fd;
    images[key] = statsFd;
    const data: FormData = { hasCabin: '1', statsKey: key, formImages: images };
    return { binding: formBindingData.createFormBindingData(data), fds: fds };
  } catch (_) {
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

async function refreshForms(context: common.UIAbilityContext, stats: WidgetStats): Promise<void> {
  const ids: string[] = formIds(context);
  try {
    const running = await formProvider.getPublishedRunningFormInfos();
    for (let index = 0; index < running.length; index++) {
      if (ids.indexOf(running[index].formId) < 0) {
        ids.push(running[index].formId);
      }
    }
  } catch (_) {
    // The persisted ids are enough when the form service is unavailable.
  }
  if (ids.length === 0) {
    return;
  }
  const opened = openImage(context, stats);
  if (!opened) {
    return;
  }
  try {
    for (let index = 0; index < ids.length; index++) {
      try {
        await formProvider.updateForm(ids[index], opened.binding);
      } catch (_) {
        // The form may have been removed since it was stored.
      }
    }
    try {
      await formProvider.reloadForms(context, 'entry', 'CabinFormAbility', 'cabin');
      await formProvider.reloadForms(context, 'entry', 'CabinFormAbility', 'cabin_stats');
    } catch (_) {
      // Reload is best-effort; updateForm already delivered the images.
    }
  } finally {
    for (let index = 0; index < opened.fds.length; index++) {
      try {
        fileIo.closeSync(opened.fds[index]);
      } catch (_) {
        // The form service may have closed the descriptor.
      }
    }
  }
}

/** Renders both widget images and refreshes every widget. */
export async function publishCabin(context: common.UIAbilityContext, api: ApiClient | undefined,
  layers: RoomLayer[], stats: WidgetStats): Promise<void> {
  await writeStatsFile(context, stats);
  await writeCabinWidgetPng(context, api, layers, 900);
  await writeCabinWidgetPng(context, api, layers, 900, stats);
  await refreshForms(context, stats);
}

export async function publishSignedOut(context: common.UIAbilityContext): Promise<void> {
  await writeStatsFile(context, emptyStats());
  await writeCabinWidgetPng(context, undefined, [], 900);
  await writeCabinWidgetPng(context, undefined, [], 900, emptyStats());
  await refreshForms(context, emptyStats());
}
