import { Box, Section, Table } from 'tgui-core/components';

import { useBackend } from '../../backend';
import type { HordeMenuData } from './types';

export const HistoryTab = () => {
  const { data } = useBackend<HordeMenuData>();
  const { history } = data;

  return (
    <Section fill scrollable title="Nights survived">
      {history.length ? (
        <Table className="HordeMenu__table">
          <Table.Row header>
            <Table.Cell>Night</Table.Cell>
            <Table.Cell>Theme</Table.Cell>
            <Table.Cell>Mutator</Table.Cell>
            <Table.Cell>Players</Table.Cell>
            <Table.Cell>Waves</Table.Cell>
            <Table.Cell>Threat budget spent</Table.Cell>
          </Table.Row>
          {history.map((night, index) => (
            <Table.Row key={index}>
              <Table.Cell>{night.number}</Table.Cell>
              <Table.Cell>
                {night.theme}
                {night.warband && ` (${night.warband})`}
              </Table.Cell>
              <Table.Cell>{night.mutator ?? 'None'}</Table.Cell>
              <Table.Cell>{night.players}</Table.Cell>
              <Table.Cell>{night.waves}</Table.Cell>
              <Table.Cell>{night.spent} TP</Table.Cell>
            </Table.Row>
          ))}
        </Table>
      ) : (
        <Box className="HordeMenu__empty">No night has yet passed.</Box>
      )}
    </Section>
  );
};
