export type Chart = {
  z: number;
  stamp: number;
  since: number;
  changes: string | null;
  cells: string | null;
};

export type Picture = {
  stamp: number;
  cells: Uint8Array;
  url: string;
  seen: number[];
};

export const LEGEND: { name: string; color: string | null }[] = [
  { name: 'Open air', color: null },
  { name: 'Grass', color: '#8a9e5c' },
  { name: 'Dirt', color: '#a08660' },
  { name: 'Road', color: '#c7b083' },
  { name: 'Sand', color: '#d8c690' },
  { name: 'Snow', color: '#e4e6e1' },
  { name: 'Cave floor', color: '#91887b' },
  { name: 'Stone floor', color: '#aaa69b' },
  { name: 'Wooden floor', color: '#b58d5c' },
  { name: 'Carpet', color: '#9c4f47' },
  { name: 'Roof', color: '#7d5a4a' },
  { name: 'Water', color: '#4f7ea3' },
  { name: 'Lava', color: '#d5672c' },
  { name: 'Rock', color: '#5a544c' },
  { name: 'Stone wall', color: '#6e6a63' },
  { name: 'Wooden wall', color: '#5f4029' },
  { name: 'Foliage', color: '#62803f' },
  { name: 'Tree', color: '#3c5a30' },
  { name: 'Fence', color: '#7b5c3a' },
  { name: 'Stairs', color: '#e0cf9f' },
  { name: 'Window', color: '#a5cbd6' },
  { name: 'Door', color: '#cf8a2e' },
  { name: 'Open door', color: '#ecc98a' },
  { name: 'Furniture', color: '#8b6f4a' },
  { name: 'Shallow water', color: '#86b3cc' },
  { name: 'Deep water', color: '#4f7ea3' },
  { name: 'Acid', color: '#a9d42f' },
  { name: 'Murky water', color: '#6f6a1f' },
  { name: 'Blood', color: '#7c1f1f' },
  { name: 'Void', color: '#2a2338' },
  { name: 'Metal floor', color: '#7f8c96' },
  { name: 'Metal wall', color: '#3d5266' },
];

export const UNSEEN = 0xe0;
export const BUILDING = 0xe1;

const KIND_MASK = 31;
const DEPTH_SHIFT = 5;
const DEPTH_SHADE = [0, 0.26, 0.44, 0.58];
const SHADOW = [36, 28, 20];

const toneOf = (color: string) =>
  [1, 3, 5].map((at) => Number.parseInt(color.slice(at, at + 2), 16));

const BUILDING_TONE = toneOf('#4a3a2e');

const TONES = LEGEND.map(({ color }) => (color ? toneOf(color) : null));

export const kindOf = (cell: number) => cell & KIND_MASK;

export const depthOf = (cell: number) => cell >> DEPTH_SHIFT;

export const unpack = (text: string, size: number) => {
  const runs = atob(text);
  const cells = new Uint8Array(size);
  let cursor = 0;
  for (let at = 0; at + 1 < runs.length; at += 2) {
    const length = runs.charCodeAt(at);
    cells.fill(runs.charCodeAt(at + 1), cursor, cursor + length);
    cursor += length;
  }
  return cells;
};

const patch = (held: Uint8Array, text: string) => {
  const changes = atob(text);
  const cells = held.slice();
  for (let at = 0; at + 3 < changes.length; at += 4) {
    const index =
      changes.charCodeAt(at) |
      (changes.charCodeAt(at + 1) << 8) |
      (changes.charCodeAt(at + 2) << 16);
    cells[index] = changes.charCodeAt(at + 3);
  }
  return cells;
};

export const read = (
  chart: Chart,
  held: Picture | undefined,
  size: number,
): Uint8Array | null => {
  if (chart.cells) {
    return unpack(chart.cells, size);
  }
  if (chart.changes && held?.stamp === chart.since) {
    return patch(held.cells, chart.changes);
  }
  return null;
};

export const draw = (
  stamp: number,
  cells: Uint8Array,
  width: number,
  height: number,
  air?: string,
): Picture => {
  const airTone = air ? toneOf(air) : null;
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const context = canvas.getContext('2d');
  const seen = new Set<number>();
  if (!context) {
    return { stamp, cells, url: '', seen: [] };
  }
  const image = context.createImageData(width, height);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const cell = cells[y * width + x];
      const tone =
        cell === BUILDING
          ? BUILDING_TONE
          : (TONES[kindOf(cell)] ?? (cell === UNSEEN ? null : airTone));
      if (!tone) {
        continue;
      }
      seen.add(kindOf(cell));
      const shade = DEPTH_SHADE[depthOf(cell)] ?? 0;
      const at = ((height - 1 - y) * width + x) * 4;
      for (let channel = 0; channel < 3; channel++) {
        image.data[at + channel] =
          tone[channel] + (SHADOW[channel] - tone[channel]) * shade;
      }
      image.data[at + 3] = 255;
    }
  }
  context.putImageData(image, 0, 0);
  return {
    stamp,
    cells,
    url: canvas.toDataURL(),
    seen: [...seen].sort((a, b) => a - b),
  };
};
