import { Button, Section } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { KnobRow } from './common';
import type { HordeMenuData } from './types';

export const TuningTab = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { tuned, tuning } = data;
  const changed = Object.values(tuned).some(([now, usual]) => now !== usual);

  return (
    <Section
      fill
      scrollable
      title="Rule tuning (changes apply to next night)"
      buttons={
        <Button.Confirm
          icon="rotate-left"
          disabled={!changed}
          onClick={() => act('untune')}
        >
          Reset all
        </Button.Confirm>
      }
    >
      <div className="HordeMenu__tuning">
        {Object.entries(tuning).map(([group, knobs]) => (
          <Section key={group} title={group}>
            {knobs.map((knob) => {
              const [now, usual] = tuned[knob.key];
              return (
                <KnobRow
                  key={knob.key}
                  knob={knob}
                  value={now}
                  usual={usual}
                  changed={now !== usual}
                  onChange={(value) => act('tune', { key: knob.key, value })}
                  onReset={() => act('untune', { key: knob.key })}
                />
              );
            })}
          </Section>
        ))}
      </div>
    </Section>
  );
};
