import { common } from '@kit.AbilityKit';
import { LengthMetricsUnit } from '@kit.ArkUI';
import { fileIo } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { util } from '@kit.ArkTS';
import { Box, RoomLayer } from '../models/Donor';
import { MOCHI_ART } from '../models/MochiGeometry';
import { ApiClient } from '../services/ApiClient';
import { CABIN_WIDTH, CABIN_HEIGHT, cabinLayers } from '../ui/CabinScene';
import { Theme } from '../ui/Theme';
import { saveThemeSources, writeAsset } from './ThemeFiles';

// Huawei Themes scales this virtual width to the physical display. Use a single
// uniform scale for all layers, then center vertically at runtime.
const WIDTH = 1080;
const FIT = WIDTH * 0.84 / CABIN_WIDTH;

function bounds(box: Box): string {
  const x = (WIDTH - CABIN_WIDTH * FIT) / 2 + box.x * FIT;
  const y = (box.y - CABIN_HEIGHT / 2) * FIT;
  return 'x="' + x.toFixed(2) + '" y="#screen_height/2' + (y < 0 ? '' : '+') + y.toFixed(2) +
    '" w="' + (box.w * FIT).toFixed(2) + '" h="' + (box.h * FIT).toFixed(2) + '"';
}

function jumpingMochi(): string {
  const positions: string[] = ['<Position x="0" y="0" time="0"/>'];
  for (let beat = 0; beat < 7; beat++) {
    const start = 800 + beat * 300;
    for (let i = 0; i <= 8; i++) {
      if (beat > 0 && i === 0) continue;
      const t = i / 8;
      const y = -Math.round(48 * FIT * 4 * t * (1 - t));
      positions.push('<Position x="0" y="' + y + '" time="' + Math.round(start + 300 * t) + '"/>');
    }
  }
  positions.push('<Position x="0" y="0" time="4000"/>');
  return '<PositionAnimation repeat="3">' + positions.join('') + '</PositionAnimation>';
}

async function encodeMap(map: image.PixelMap, format: string): Promise<ArrayBuffer> {
  const packer = image.createImagePacker();
  try {
    return await packer.packToData(map, { format, quality: 92 });
  } finally {
    await packer.release();
  }
}

async function asPng(bytes: ArrayBuffer): Promise<ArrayBuffer> {
  const source = image.createImageSource(bytes);
  try {
    const bitmap = await source.createPixelMap();
    try {
      return await encodeMap(bitmap, 'image/png');
    } finally {
      await bitmap.release();
    }
  } finally {
    await source.release();
  }
}

async function animatedLayer(home: string, index: number, sprite: RoomLayer, bytes: ArrayBuffer): Promise<string> {
  const source = image.createImageSource(bytes);
  try {
    const delays = await source.getDelayTimeList();
    const count = await source.getFrameCount();
    let elapsed = 0;
    const frames: string[] = [];
    const prefix = 'sprite-' + index + '-';
    for (let i = 0; i < count; i++) {
      const name = prefix + i + '.png';
      const map = await source.createPixelMap({ index: i });
      try {
        await writeAsset(home + '/' + name, await encodeMap(map, 'image/png'));
      } finally {
        await map.release();
      }
      frames.push('<Source src="' + name + '" time="' + elapsed + '"/>');
      elapsed += Math.max(20, delays[i] || 100);
    }
    frames.push('<Source src="' + prefix + '0.png" time="' + elapsed + '"/>');
    const repeats = Math.max(1, Math.round(12000 / elapsed));
    return '<Image src="' + prefix + '0.png" ' + bounds(sprite.box) + ' scaleType="fill">' +
      '<SourcesAnimation repeat="' + repeats + '">' + frames.join('') + '</SourcesAnimation></Image>';
  } finally {
    await source.release();
  }
}

async function fallback(preview: image.PixelMap): Promise<ArrayBuffer> {
  const size = (await preview.getImageInfo()).size;
  const canvas = new OffscreenCanvasRenderingContext2D(3120, 3120, new RenderingContextSettings(true),
    LengthMetricsUnit.PX);
  canvas.fillStyle = Theme.cream;
  canvas.fillRect(0, 0, 3120, 3120);
  const height = WIDTH * size.height / size.width;
  canvas.drawImage(preview, (3120 - WIDTH) / 2, (3120 - height) / 2, WIDTH, height);
  const map = canvas.getPixelMap(0, 0, 3120, 3120);
  try {
    return await encodeMap(map, 'image/jpeg');
  } finally {
    await map.release();
  }
}

export async function exportLiveCabin(context: common.UIAbilityContext, api: ApiClient,
  layers: RoomLayer[], preview: image.PixelMap): Promise<boolean> {
  const directory = context.cacheDir + '/cabin-home-' + Date.now();
  const home = directory + '/home';
  await fileIo.mkdir(home, true);
  try {
    const xml: string[] = ['<?xml version="1.0" encoding="UTF-8"?>',
      '<Wallpaper screenWidth="1080" frameRate="30">',
      '<Rectangle x="0" y="0" w="#screen_width" h="#screen_height" fillColor="' + Theme.cream + '"/>'];
    const room: RoomLayer = { id: 'room', url: 'room.webp', name: 'Cabin', z: 0,
      box: { x: 0, y: 0, w: CABIN_WIDTH, h: CABIN_HEIGHT } };
    const sprites = [room, ...cabinLayers(layers)];
    for (let index = 0; index < sprites.length; index++) {
      const sprite = sprites[index];
      const local = sprite === room || sprite.url === MOCHI_ART;
      const bytes = local ? (await context.resourceManager.getRawFileContent(sprite.url)).buffer as ArrayBuffer
        : await api.mediaBytes(sprite.url);
      if (sprite.url.toLowerCase().endsWith('.gif')) {
        xml.push(await animatedLayer(home, index, sprite, bytes));
      } else {
        const name = 'sprite-' + index + '.png';
        await writeAsset(home + '/' + name, await asPng(bytes));
        xml.push('<Image src="' + name + '" ' + bounds(sprite.box) + ' scaleType="fill">' +
          (sprite.url === MOCHI_ART ? jumpingMochi() : '') + '</Image>');
      }
      if (sprite.vinyl) {
        const canvas = new OffscreenCanvasRenderingContext2D(98, 49, new RenderingContextSettings(true),
          LengthMetricsUnit.PX);
        canvas.beginPath();
        canvas.ellipse(49, 24.5, 49, 24.5, 0, 0, 2 * Math.PI);
        canvas.fillStyle = '#43312D';
        canvas.fill();
        canvas.beginPath();
        canvas.ellipse(49, 24.5, 21, 11, 0, 0, 2 * Math.PI);
        canvas.fillStyle = sprite.vinyl.color;
        canvas.fill();
        const vinyl = canvas.getPixelMap(0, 0, 98, 49);
        try {
          await writeAsset(home + '/vinyl.png', await encodeMap(vinyl, 'image/png'));
        } finally {
          await vinyl.release();
        }
        xml.push('<Image src="vinyl.png" ' + bounds({ x: 183.5, y: 1146.5, w: 98, h: 49 }) + '/>');
      }
    }
    xml.push('</Wallpaper>');
    await writeAsset(home + '/manifest.xml', new util.TextEncoder().encodeInto(xml.join('\n')).buffer as ArrayBuffer);
    await writeAsset(directory + '/home-fallback.jpg', await fallback(preview));
    return await saveThemeSources(context, directory);
  } finally {
    await fileIo.rmdir(directory).catch(() => {});
  }
}
