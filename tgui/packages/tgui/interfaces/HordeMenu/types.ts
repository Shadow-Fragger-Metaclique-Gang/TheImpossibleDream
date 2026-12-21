import type { BooleanLike } from 'tgui-core/react';

export type Knob = {
  key: string;
  name: string;
  min: number;
  max: number;
  step: number;
  hint: string;
  scale: number;
  unit: string;
};

export type Clock = {
  started: BooleanLike;
  now: number;
  phase: string;
  next: string;
  left: number;
  held: BooleanLike;
  rate: number;
  usual_rate: number;
  override: string | null;
};

export type RosterUnit = {
  path: string;
  name: string;
  cost: number;
  share: number;
};

export type Night = {
  live: BooleanLike;
  number: number;
  theme: string;
  warband: string | null;
  mutator: string | null;
  replaced: BooleanLike;
  odd_pairing: BooleanLike;
  omen: string;
  mutator_omen: string | null;
  players: number;
  wave: number;
  stage: string;
  stage_left: number | null;
  next_group: number | null;
  spent: number;
  total_spent: number;
  alive: number;
  ambushers: number;
  pending: string[];
  pending_cost: number;
  roster: RosterUnit[];
  knobs: Record<string, number>;
  overrides: string[];
  bounty: number;
};

export type Director = {
  ai_paused: BooleanLike;
  spawning_paused: BooleanLike;
  near_spawns: BooleanLike;
  pressure: number;
  quiet_nights: number;
};

export type Marcher = {
  ref: string;
  name: string;
  kind: string;
  health: number;
  task: string;
  mood: string;
  ordered: BooleanLike;
  ambusher: BooleanLike;
  selected: BooleanLike;
  x: number;
  y: number;
  z: number;
};

export type Wound = {
  name: string;
  count: number;
  critical: BooleanLike;
  mortal: BooleanLike;
  bleed: number;
  internal: BooleanLike;
};

export type Limb = {
  zone: string;
  name: string;
  brute: number;
  burn: number;
  max: number;
  disabled: BooleanLike;
  wounds: Wound[];
};

export type Detail = {
  ref: string;
  name: string;
  path: string;
  health: number;
  stat: number;
  task: string | null;
  mood: string | null;
  ordered: BooleanLike;
  issuer: string | null;
  frozen: BooleanLike;
  area: string;
  target: string | null;
  target_distance: number | null;
  thought: string | null;
  held: string | null;
  path_left: number;
  cost: number;
  blood_lost: number | null;
  bleed_rate: number;
  threats: { name: string; threat: number }[];
  hp?: number;
  max_hp?: number;
  wounds?: Wound[];
  limbs?: Limb[];
  missing?: string[];
  pain?: number;
  pain_limit?: number;
};

export type Player = {
  ref: string;
  name: string;
  ckey: string;
  health: number;
  stat: number;
  pressure: number;
  haven: BooleanLike;
  hunters: number;
  x: number;
  y: number;
  z: number;
};

export type PastNight = {
  number: number;
  theme: string;
  warband: string | null;
  mutator: string | null;
  players: number;
  waves: number;
  spent: number;
};

export type Unit = {
  path: string;
  name: string;
  cost: number;
  theme: string;
};

export type Chart = {
  z: number;
  stamp: number;
  since: number;
  changes: string | null;
  cells: string | null;
};

export type HordeMenuData = {
  units: Unit[];
  themes: { name: string; weight: number; warbands: string[] }[];
  mutators: {
    name: string;
    omen: string;
    budget_mult: number;
    cap_mult: number;
    tier_cap_mult: number;
  }[];
  night_knobs: Knob[];
  tuning: Record<string, Knob[]>;
  phases: Record<string, number>;
  lodges: { x: number; y: number; w: number; h: number }[];
  world_size: [number, number];
  ground_z: number;
  levels: number[];
  chart?: Chart;
  clock: Clock;
  night: Night | null;
  director: Director;
  tuned: Record<string, [number, number]>;
  mobs: Marcher[];
  detail: Detail | null;
  players: Player[];
  history: PastNight[];
  click_mode: string | null;
  hold_on_arrival: BooleanLike;
  spawn_path: string | null;
  spawn_amount: number;
};
