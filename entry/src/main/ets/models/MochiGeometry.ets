import { Box, RoomLayer } from './Donor';

export interface Point {
  x: number;
  y: number;
}

export interface SpriteOutline {
  nw: number;
  nh: number;
  bottom: number[];
}

export interface Outline {
  box: Box;
  z: number;
  pixels?: SpriteOutline;
}

export const MOCHI_ART: string = 'mochi-floor.webp';
export const MOCHI_WIDTH: number = 138;
export const MOCHI_HEIGHT: number = 133;
export const MOCHI_BED_Z: number = 10405;
export const MOCHI_FLOOR_Z: number = 10750;
export const FURNITURE_Z: number = 10000;
export const FLOOR_HOME: Point = { x: 1119, y: 1423 };
export const BED_LAUNCH: Point = { x: 1370, y: 1388 };

const WANDER_AREA: Point[] = [
  { x: 918, y: 941 }, { x: 1629, y: 1300 }, { x: 918, y: 1661 }, { x: 206, y: 1300 }
];

const BED_FEET: Point[] = [
  { x: 1278, y: 1115 }, { x: 1261, y: 1135 }, { x: 1274, y: 1050 }
];

export function mochiBox(foot: Point): Box {
  return { x: foot.x - MOCHI_WIDTH / 2, y: foot.y - MOCHI_HEIGHT, w: MOCHI_WIDTH, h: MOCHI_HEIGHT };
}

export function footOf(box: Box): Point {
  return { x: box.x + box.w / 2, y: box.y + box.h };
}

export function bedFoot(layers: RoomLayer[]): Point | undefined {
  const bed = layers.find((layer: RoomLayer) => layer.id === 'bed');
  return bed ? (BED_FEET[(bed.upgrade?.level ?? 1) - 1] ?? BED_FEET[0]) : undefined;
}

export function insideFloor(point: Point): boolean {
  let sign = 0;
  for (let i = 0; i < WANDER_AREA.length; i++) {
    const a = WANDER_AREA[i];
    const b = WANDER_AREA[(i + 1) % WANDER_AREA.length];
    const cross = (b.x - a.x) * (point.y - a.y) - (b.y - a.y) * (point.x - a.x);
    if (cross === 0) {
      continue;
    }
    if (sign !== 0 && Math.sign(cross) !== sign) {
      return false;
    }
    sign = Math.sign(cross);
  }
  return true;
}

function makeFloorGrid(): Point[] {
  const points: Point[] = [];
  for (let y = 900; y <= 1700; y += 16) {
    for (let x = 200; x <= 1640; x += 16) {
      const point: Point = { x: x, y: y };
      if (insideFloor(point)) {
        points.push(point);
      }
    }
  }
  return points;
}

const FLOOR_GRID: Point[] = makeFloorGrid();

export function bottomRows(rgba: Uint8Array, width: number, height: number, stride: number): number[] {
  const bottom: number[] = [];
  for (let x = 0; x < width; x++) {
    let y = height - 1;
    while (y >= 0 && rgba[y * stride + x * 4 + 3] <= 40) {
      y--;
    }
    bottom.push(y);
  }
  return bottom;
}

function frontEdge(outline: Outline, x0: number, x1: number): number | undefined {
  const box = outline.box;
  const from = Math.max(Math.ceil(x0), Math.ceil(box.x));
  const to = Math.min(x1, box.x + box.w);
  if (from >= to) {
    return undefined;
  }
  const pixels = outline.pixels;
  if (!pixels || !pixels.nw || !pixels.nh) {
    return box.y + box.h;
  }
  let edge: number | undefined;
  for (let x = from; x < to; x++) {
    const col = Math.min(pixels.nw - 1, Math.floor((x - box.x) * pixels.nw / box.w));
    const row = pixels.bottom[col];
    if (row >= 0) {
      edge = Math.max(edge ?? -Infinity, box.y + (row + 1) * box.h / pixels.nh);
    }
  }
  return edge;
}

export function free(point: Point, outlines: Outline[]): boolean {
  return insideFloor(point) && outlines.every((outline: Outline) => {
    const edge = frontEdge(outline, point.x - 70, point.x + 70);
    return edge === undefined || point.y >= edge + 30;
  });
}

export function nearestFree(target: Point, outlines: Outline[]): Point | undefined {
  let best: Point | undefined;
  let distance = Infinity;
  for (const point of FLOOR_GRID) {
    const candidate = (point.x - target.x) ** 2 + (point.y - target.y) ** 2;
    if (candidate < distance && free(point, outlines)) {
      best = point;
      distance = candidate;
    }
  }
  return best;
}

export function hops(from: Point, to: Point): Point[] {
  const count = Math.max(1, Math.round(Math.hypot(to.x - from.x, to.y - from.y) / 70));
  const stops: Point[] = [];
  for (let i = 1; i <= count; i++) {
    stops.push({ x: from.x + (to.x - from.x) * i / count, y: from.y + (to.y - from.y) * i / count });
  }
  return stops;
}

export function walkable(from: Point, to: Point, outlines: Outline[]): boolean {
  return hops(from, to).every((stop: Point) => free(stop, outlines));
}

export function randomFloorPoint(from: Point, outlines: Outline[]): Point {
  let best = from;
  for (let i = 0; i < 60; i++) {
    const point: Point = { x: 206 + Math.random() * (1629 - 206), y: 941 + Math.random() * (1661 - 941) };
    if (free(point, outlines) && walkable(from, point, outlines)) {
      best = point;
      if (Math.hypot(point.x - from.x, point.y - from.y) >= 120) {
        break;
      }
    }
  }
  return best;
}

export function floorZIndex(outlines: Outline[], box: Box): number {
  let furthest = MOCHI_FLOOR_Z;
  let front = Infinity;
  for (const outline of outlines) {
    furthest = Math.max(furthest, outline.z);
    const edge = frontEdge(outline, box.x, box.x + box.w);
    if (edge !== undefined && edge > box.y + box.h) {
      front = Math.min(front, outline.z);
    }
  }
  return front < Infinity ? 2 * front - 1 : 2 * furthest + 1;
}

export function onMochi(box: Box, x: number, y: number): boolean {
  return ((x - box.x - box.w / 2) / (box.w * 0.46)) ** 2 +
    ((y - box.y - box.h * 0.55) / (box.h * 0.46)) ** 2 <= 1;
}
