import { useState } from 'react';
import { Stack, Tabs } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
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
  { name: 'Horde', icon: 'skull', view: HordeTab },
  { name: 'Night', icon: 'moon', view: NightTab },
  { name: 'Spawn', icon: 'dungeon', view: SpawnTab },
  { name: 'Survivors', icon: 'users', view: PlayersTab },
  { name: 'Map', icon: 'map', view: MapTab },
  { name: 'Tuning', icon: 'sliders', view: TuningTab },
  { name: 'History', icon: 'book', view: HistoryTab },
];

export const HordeMenu = () => {
  const { data } = useBackend<HordeMenuData>();
  const [tab, setTab] = useState('Horde');
  const View = (TABS.find((entry) => entry.name === tab) ?? TABS[0]).view;

  return (
    <Window title="Horde Menu" width={1120} height={800} theme="horde">
      <Window.Content className="HordeMenu">
        <Stack fill vertical>
          <Stack.Item>
            <Header />
          </Stack.Item>
          <Stack.Item>
            <Tabs fluid>
              {TABS.map((entry) => (
                <Tabs.Tab
                  key={entry.name}
                  icon={entry.icon}
                  selected={tab === entry.name}
                  onClick={() => setTab(entry.name)}
                >
                  {entry.name}
                </Tabs.Tab>
              ))}
            </Tabs>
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
