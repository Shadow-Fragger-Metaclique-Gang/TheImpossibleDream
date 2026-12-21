import { healthColor } from './common';
import type { Limb } from './types';

const SHAPES: Record<string, string> = {
  head: 'M50 4c9 0 14 7 14 16s-6 17-14 17-14-8-14-17S41 4 50 4z',
  chest: 'M33 41h34l5 8-5 47H33l-5-47z',
  r_arm: 'M26 43l-8 6-8 46 8 3 11-40z',
  l_arm: 'M74 43l8 6 8 46-8 3-11-40z',
  r_leg: 'M33 99h15l-2 64H33l-4-40z',
  l_leg: 'M52 99h15l4 24-4 40H54z',
  taur: 'M33 99h34l20 14v30H74v20h-9v-20H35v20h-9v-20H13v-30z',
};

type Props = {
  limbs: Limb[];
  missing: string[];
  picked: string | null;
  onPick: (zone: string) => void;
};

export const BodyDiagram = (props: Props) => {
  const { limbs, missing, picked, onPick } = props;

  return (
    <svg viewBox="0 0 100 168" className="HordeMenu__body">
      {missing.map(
        (zone) =>
          SHAPES[zone] && (
            <path key={zone} d={SHAPES[zone]} className="HordeMenu__limbGone">
              <title>Severed</title>
            </path>
          ),
      )}
      {limbs.map((limb) => {
        const left = 100 - ((limb.brute + limb.burn) / (limb.max || 1)) * 100;
        const critical = limb.wounds.some((wound) => wound.critical);
        return (
          SHAPES[limb.zone] && (
            <path
              key={limb.zone}
              d={SHAPES[limb.zone]}
              style={{ fill: healthColor(left) }}
              className={`HordeMenu__limb ${
                critical ? 'HordeMenu__limb--critical' : ''
              } ${picked === limb.zone ? 'HordeMenu__limb--picked' : ''}`}
              onClick={() => onPick(limb.zone)}
            >
              <title>{`${limb.name}: ${Math.max(0, Math.round(left))}%`}</title>
            </path>
          )
        );
      })}
    </svg>
  );
};
