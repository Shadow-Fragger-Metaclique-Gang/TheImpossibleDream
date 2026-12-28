import { Box, Button, Section, Table } from 'tgui-core/components';

import { useBackend } from '../../backend';
import { SEAL_AMBER } from '../common/parchment';
import { healthColor, Meter } from './common';
import type { HordeMenuData } from './types';

const STATES = ['Awake', 'Fading', 'Unconscious', 'Dead'];

export const PlayersTab = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { mobs, players } = data;
  const amount = mobs.filter((mob) => mob.selected).length;

  return (
    <Section fill scrollable title={`Survivors (${players.length})`}>
      {players.length ? (
        <Table className="HordeMenu__table">
          <Table.Row header>
            <Table.Cell>Name</Table.Cell>
            <Table.Cell>Health</Table.Cell>
            <Table.Cell>Pressure</Table.Cell>
            <Table.Cell>Where</Table.Cell>
            <Table.Cell>Hunters to come</Table.Cell>
            <Table.Cell />
          </Table.Row>
          {players.map((player) => (
            <Table.Row key={player.ref}>
              <Table.Cell>
                {player.name}
                <Box className="HordeMenu__muted">
                  {player.ckey} · {STATES[player.stat] ?? player.stat}
                </Box>
              </Table.Cell>
              <Table.Cell width="9rem">
                <Meter
                  slim
                  share={player.health}
                  color={healthColor(player.health)}
                  label={`${Math.round(player.health)}%`}
                />
              </Table.Cell>
              <Table.Cell width="9rem">
                <Meter
                  slim
                  share={player.pressure}
                  color={SEAL_AMBER}
                  label={`${player.pressure}`}
                />
              </Table.Cell>
              <Table.Cell>
                {player.haven ? 'At the lodge' : 'In the wild'}
                <Box className="HordeMenu__muted">
                  {player.x}, {player.y}, {player.z}
                </Box>
              </Table.Cell>
              <Table.Cell>{player.hunters || 'None'}</Table.Cell>
              <Table.Cell textAlign="right">
                <Button
                  icon="eye"
                  onClick={() => act('follow', { ref: player.ref })}
                >
                  Follow
                </Button>
                <Button
                  icon="crosshairs"
                  disabled={!amount}
                  onClick={() =>
                    act('order_player', { ref: player.ref, scope: 'selected' })
                  }
                >
                  Send selected ({amount})
                </Button>
                <Button.Confirm
                  icon="skull"
                  color="bad"
                  disabled={!mobs.length}
                  onClick={() =>
                    act('order_player', { ref: player.ref, scope: 'all' })
                  }
                >
                  Send everyone
                </Button.Confirm>
              </Table.Cell>
            </Table.Row>
          ))}
        </Table>
      ) : (
        <Box className="HordeMenu__empty">No players are in the world.</Box>
      )}
    </Section>
  );
};
