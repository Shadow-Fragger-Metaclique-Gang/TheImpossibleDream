import { Box, Button, Icon, NumberInput, Stack } from 'tgui-core/components';

import {
  INK_FAINT,
  INK_SOFT,
  SEAL_AMBER,
  SEAL_BLUE,
  SEAL_GREEN,
  SEAL_RED,
  SEAL_RED_SOFT,
} from '../common/parchment';
import type { Knob } from './types';

export const MOODS: Record<
  string,
  { icon: string; color: string; label: string }
> = {
  attack: { icon: 'crosshairs', color: SEAL_RED, label: 'Ordered to attack' },
  move: { icon: 'location-arrow', color: SEAL_GREEN, label: 'Ordered to move' },
  hold: { icon: 'shield-halved', color: SEAL_BLUE, label: 'Holding' },
  frozen: {
    icon: 'snowflake',
    color: `color-mix(in srgb, ${SEAL_BLUE} 55%, ${SEAL_GREEN})`,
    label: 'Frozen',
  },
  fight: { icon: 'khanda', color: SEAL_RED_SOFT, label: 'Fighting' },
  hunt: { icon: 'paw', color: SEAL_AMBER, label: 'Hunting' },
  march: { icon: 'person-walking', color: INK_SOFT, label: 'Marching' },
  retreat: {
    icon: 'person-running',
    color: `color-mix(in srgb, ${SEAL_BLUE} 40%, ${INK_FAINT})`,
    label: 'Fleeing',
  },
  down: { icon: 'bed', color: INK_FAINT, label: 'Down' },
};

export const moodOf = (mood: string | null) => MOODS[mood ?? ''] ?? MOODS.march;

const blend = (share: number, full: string, empty: string) =>
  `color-mix(in oklch, ${full} ${Math.max(0, Math.min(100, share))}%, ${empty})`;

export const healthColor = (share: number) =>
  blend(share, SEAL_GREEN, SEAL_RED);

export const pressureColor = (share: number) =>
  blend(share, SEAL_RED, SEAL_AMBER);

export const duration = (seconds: number) => {
  const minutes = Math.floor(seconds / 60);
  const rest = Math.floor(seconds % 60);
  return minutes ? `${minutes}m ${`${rest}`.padStart(2, '0')}s` : `${rest}s`;
};

export const capitalize = (text: string) =>
  text.charAt(0).toUpperCase() + text.slice(1);

type MeterProps = {
  share: number;
  color: string;
  label?: string;
  slim?: boolean;
};

export const Meter = (props: MeterProps) => {
  const { share, color, label, slim } = props;

  return (
    <div className={`HordeMenu__meter ${slim ? 'HordeMenu__meter--slim' : ''}`}>
      <div
        className="HordeMenu__meterFill"
        style={{
          width: `${Math.max(0, Math.min(100, share))}%`,
          backgroundColor: color,
        }}
      />
      {label && <span className="HordeMenu__meterLabel">{label}</span>}
    </div>
  );
};

type KnobRowProps = {
  knob: Knob;
  value: number;
  changed: boolean;
  usual?: number;
  onChange: (value: number) => void;
  onReset: () => void;
};

export const KnobRow = (props: KnobRowProps) => {
  const { knob, value, changed, usual, onChange, onReset } = props;

  return (
    <div className={`HordeMenu__knob ${changed ? 'HordeMenu__knob--on' : ''}`}>
      <div className="HordeMenu__knobName" title={knob.hint}>
        {knob.name}
      </div>
      <NumberInput
        width="5.5rem"
        minValue={knob.min}
        maxValue={knob.max}
        step={knob.step}
        unit={knob.unit}
        value={value}
        onChange={onChange}
      />
      <Button
        icon="rotate-left"
        color="transparent"
        disabled={!changed}
        tooltip={usual === undefined ? 'Back to the roll' : `Back to ${usual}`}
        onClick={onReset}
      />
    </div>
  );
};

type StatProps = {
  icon: string;
  label: string;
  value: string | number;
  color?: string;
};

export const Stat = (props: StatProps) => {
  const { icon, label, value, color } = props;

  return (
    <Stack className="HordeMenu__stat" align="center">
      <Stack.Item>
        <Icon name={icon} color={color} />
      </Stack.Item>
      <Stack.Item>
        <Box className="HordeMenu__statValue">{value}</Box>
        <Box className="HordeMenu__statLabel">{label}</Box>
      </Stack.Item>
    </Stack>
  );
};
