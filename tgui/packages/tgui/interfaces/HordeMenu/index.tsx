import { useState } from 'react';
import { Stack } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import { tabBarStyle, tabStyle } from '../common/parchment';
import { Header } from './Header';
import { HistoryTab } from './HistoryTab';
import { HordeTab } from './HordeTab';
import { MapTab } from './MapTab';
import { NightTab } from './NightTab';
import { PlayersTab } from './PlayersTab';
import { SpawnTab } from './SpawnTab';
import { TuningTab } from './TuningTab';
import type { HordeMenuData } from './types';

const TABS = [
  { name: 'Horde', view: HordeTab },
  { name: 'Night', view: NightTab },
  { name: 'Spawn', view: SpawnTab },
  { name: 'Survivors', view: PlayersTab },
  { name: 'Map', view: MapTab },
  { name: 'Tuning', view: TuningTab },
  { name: 'History', view: HistoryTab },
];

export const HordeMenu = () => {
  const { data } = useBackend<HordeMenuData>();
  const [tab, setTab] = useState('Horde');
  const View = (TABS.find((entry) => entry.name === tab) ?? TABS[0]).view;

  return (
    <Window title="Horde Menu" width={1120} height={800} theme="parchment">
      <Window.Content className="HordeMenu">
        <Stack fill vertical>
          <Stack.Item>
            <Header />
          </Stack.Item>
          <Stack.Item style={{ ...tabBarStyle, margin: '0.25rem 0 0' }}>
            {TABS.map((entry) => (
              <div
                key={entry.name}
                style={tabStyle(tab === entry.name)}
                onClick={() => setTab(entry.name)}
              >
                {entry.name}
              </div>
            ))}
          </Stack.Item>
          {data.click_mode && (
            <Stack.Item className="HordeMenu__banner">
              Click a turf to move, or a mob to attack. Hold shift to continue
              issuing orders. Right click to cancel.
            </Stack.Item>
          )}
          <Stack.Item grow style={{ minHeight: 0 }}>
            <View />
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
