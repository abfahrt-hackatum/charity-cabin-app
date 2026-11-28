import { image } from '@kit.ImageKit';
import { describe, expect, it } from '@ohos/hypium';
import { Box } from '../../../main/ets/models/Donor';
import { STUDIO_ROOM_HEIGHT, STUDIO_ROOM_WIDTH } from '../../../main/ets/models/Studio';
import { cropStudioLayer, StudioFile } from '../../../main/ets/platform/StudioMedia';

export default function studioTest(): void {
  describe('StudioArtwork', () => {
    it('retainsRoomCoordinatesWhenCropping', 0, async () => {
      const placement: Box = { x: 100, y: 200, w: 12, h: 10 };
      const file = await fixturePng(STUDIO_ROOM_WIDTH, STUDIO_ROOM_HEIGHT, placement);
      const result = await cropStudioLayer(file);
      try {
        expect(result.box.x).assertEqual(placement.x);
        expect(result.box.y).assertEqual(placement.y);
        expect(result.box.w).assertEqual(placement.w);
        expect(result.box.h).assertEqual(placement.h);
        const info = await result.pixelMap.getImageInfo();
        expect(info.size.width).assertEqual(placement.w);
        expect(info.size.height).assertEqual(placement.h);
        expect(result.file.mime).assertEqual('image/png');
        expect(result.file.data.byteLength > 0).assertTrue();
      } finally {
        await result.pixelMap.release();
      }
    });

    it('rejectsAnIncorrectRoomAspectRatio', 0, async () => {
      const file = await fixturePng(64, 16, { x: 0, y: 0, w: 2, h: 2 });
      let message: string = '';
      try {
        const result = await cropStudioLayer(file);
        await result.pixelMap.release();
      } catch (error) {
        message = (error as Error).message;
      }
      expect(message).assertContain('room canvas');
    });

    it('rejectsACompletelyTransparentLayer', 0, async () => {
      const file = await fixturePng(STUDIO_ROOM_WIDTH, STUDIO_ROOM_HEIGHT, { x: 0, y: 0, w: 0, h: 0 });
      let message: string = '';
      try {
        const result = await cropStudioLayer(file);
        await result.pixelMap.release();
      } catch (error) {
        message = (error as Error).message;
      }
      expect(message).assertContain('visible artwork');
    });
  });
}

async function fixturePng(width: number, height: number, placement: Box): Promise<StudioFile> {
  const encoded = new ArrayBuffer(width * height * 4);
  const rgba = new Uint8Array(encoded);
  for (let y = placement.y; y < placement.y + placement.h; y++) {
    for (let x = placement.x; x < placement.x + placement.w; x++) {
      const offset = (y * width + x) * 4;
      rgba[offset] = 255;
      rgba[offset + 3] = 255;
    }
  }
  const options: image.InitializationOptions = {
    size: { width, height },
    srcPixelFormat: image.PixelMapFormat.RGBA_8888,
    pixelFormat: image.PixelMapFormat.RGBA_8888
  };
  const map = await image.createPixelMapUsingAllocator(encoded, options, image.AllocatorType.SHARE_MEMORY);
  const packer = image.createImagePacker();
  try {
    const data = await packer.packToData(map, { format: 'image/png', quality: 100 });
    return { name: 'fixture.png', mime: 'image/png', data, uri: '' };
  } finally {
    await packer.release();
    await map.release();
  }
}
