import { common } from '@kit.AbilityKit';
import { zlib } from '@kit.BasicServicesKit';
import { fileIo, picker } from '@kit.CoreFileKit';

const THEME_FILENAME: string = 'Charity-Cabin-home.zip';
let archiveSequence: number = 0;

export async function writeAsset(path: string, bytes: ArrayBuffer): Promise<void> {
  const file = await fileIo.open(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
  try {
    let offset = 0;
    while (offset < bytes.byteLength) {
      const written = await fileIo.write(file.fd, offset === 0 ? bytes : bytes.slice(offset));
      if (written <= 0) {
        throw new Error('Could not finish writing the theme asset.');
      }
      offset += written;
    }
  } finally {
    await fileIo.close(file);
  }
}

export async function saveThemeSources(context: common.UIAbilityContext, directory: string): Promise<boolean> {
  const archive = context.cacheDir + '/charity-cabin-home-' + Date.now() + '-' + (++archiveSequence) + '.zip';
  try {
    await zlib.compressFile(directory, archive, { level: zlib.CompressLevel.COMPRESS_LEVEL_DEFAULT_COMPRESSION });

    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [THEME_FILENAME];
    const destinations = await new picker.DocumentViewPicker(context).save(options);
    if (destinations.length === 0) {
      return false;
    }

    const source = await fileIo.open(archive, fileIo.OpenMode.READ_ONLY);
    try {
      const target = await fileIo.open(destinations[0], fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
      try {
        await fileIo.copyFile(source.fd, target.fd);
      } finally {
        await fileIo.close(target);
      }
    } finally {
      await fileIo.close(source);
    }
    return true;
  } finally {
    await fileIo.unlink(archive).catch(() => {});
  }
}
