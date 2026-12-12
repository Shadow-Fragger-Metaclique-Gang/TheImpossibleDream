import { useState } from 'react';
import {
  Box,
  Button,
  Collapsible,
  LabeledList,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type NodeData = {
  type: string;
  name: string;
  state: number;
  children: NodeData[];
  diagnostics?: Record<string, unknown>;
};

type AIState = {
  has_target: boolean;
  target_name: string;
  target_stat: string;
  distance_to_target?: number;
  adjacent_to_target?: boolean;
  world_time: number;
  path_length: number;
  has_move_destination?: boolean;
  move_destination?: string;
  destination_same_as_target?: boolean;
  has_running_node?: boolean;
  running_node_type?: string;
  active_node_text?: string;
  next_think_tick?: number;
  next_move_tick?: number;
  can_think?: boolean;
  can_move?: boolean;
};

type Data = {
  has_ai: boolean;
  mode: 'none' | 'verdant';
  selecting: boolean;
  mob_name: string;
  blackboard: { key: string; value: string }[];
  tree: NodeData | null;
  ai_state: AIState | null;
  selected_count: number;
  selected_mobs: string[];
  spawn_categories: Record<string, Record<string, string>>;
};

const NODE_FAILURE = 0;
const NODE_SUCCESS = 1;
const NODE_RUNNING = 2;

const nodeColor = (state: number) => {
  if (state === NODE_SUCCESS) return 'green';
  if (state === NODE_FAILURE) return 'red';
  if (state === NODE_RUNNING) return 'blue';
  return 'grey';
};

const findNode = (
  node: NodeData | null,
  path: string | null,
): NodeData | null => {
  if (!node || path === null) {
    return null;
  }
  if (path === '') {
    return node;
  }
  let current: NodeData | undefined = node;
  for (const part of path.split('/')) {
    current = current?.children?.[Number(part)];
    if (!current) {
      return null;
    }
  }
  return current;
};

type NodeViewProps = {
  node: NodeData;
  path: string;
  selectedPath: string | null;
  onNodeClick: (path: string) => void;
};

const NodeView = (props: NodeViewProps) => {
  const { node, path, selectedPath, onNodeClick } = props;
  const isSelected = selectedPath === path;

  return (
    <Box mb={1}>
      <Box
        p={1}
        backgroundColor={nodeColor(node.state)}
        textColor="white"
        style={{
          border: isSelected ? '2px solid yellow' : '1px solid black',
          borderRadius: '3px',
          cursor: 'pointer',
        }}
        onClick={() => onNodeClick(path)}
      >
        <Stack>
          <Stack.Item grow>{node.name}</Stack.Item>
          <Stack.Item>
            <Box fontSize="0.8em" opacity={0.8}>
              {node.type}
            </Box>
          </Stack.Item>
        </Stack>
      </Box>

      {node.children && node.children.length > 0 && (
        <Box
          ml={2}
          mt={0.5}
          pl={1}
          style={{ borderLeft: '1px solid rgba(255,255,255,0.2)' }}
        >
          {node.children.map(
            (child, i) =>
              child && (
                <NodeView
                  key={`${path}/${i}`}
                  node={child}
                  path={path === '' ? `${i}` : `${path}/${i}`}
                  selectedPath={selectedPath}
                  onNodeClick={onNodeClick}
                />
              ),
          )}
        </Box>
      )}
    </Box>
  );
};

const MobSpawner = () => {
  const { act, data } = useBackend<Data>();
  const categories = data.spawn_categories || {};

  return (
    <Section title="Spawn Mobs">
      {Object.keys(categories).map((category) => (
        <Collapsible
          key={category}
          title={`${category} (${Object.keys(categories[category]).length})`}
        >
          <Box style={{ maxHeight: '300px', overflowY: 'auto' }}>
            <Stack vertical>
              {Object.keys(categories[category]).map((mobName) => (
                <Stack.Item key={mobName}>
                  <Button
                    fluid
                    onClick={() =>
                      act('spawn_mob', { path: categories[category][mobName] })
                    }
                  >
                    {mobName}
                  </Button>
                </Stack.Item>
              ))}
            </Stack>
          </Box>
        </Collapsible>
      ))}
      <Box mt={1} color="label" fontSize="0.9em">
        Hint: Mobs spawn at your location
      </Box>
    </Section>
  );
};

const SelectionPanel = () => {
  const { act, data } = useBackend<Data>();

  return (
    <Section title={`Selected Mobs (${data.selected_count || 0})`}>
      <Stack vertical>
        <Stack.Item>
          <Button
            fluid
            color="good"
            icon="mouse-pointer"
            selected={data.selecting}
            onClick={() => act('start_selecting')}
          >
            {data.selecting
              ? 'Selecting... (right click to stop)'
              : 'Select Mob to Debug'}
          </Button>
        </Stack.Item>
        <Stack.Item>
          <Button
            fluid
            color="bad"
            disabled={!data.selected_count}
            onClick={() => act('delete_selected')}
          >
            Delete Selected
          </Button>
        </Stack.Item>
        <Stack.Item>
          <Button
            fluid
            disabled={!data.selected_count}
            onClick={() => act('clear_selection')}
          >
            Clear Selection
          </Button>
        </Stack.Item>
        {data.selected_mobs && data.selected_mobs.length > 0 && (
          <Stack.Item>
            <Box
              p={1}
              backgroundColor="rgba(255,255,255,0.05)"
              style={{
                maxHeight: '150px',
                overflowY: 'auto',
                fontSize: '0.9em',
              }}
            >
              {data.selected_mobs.map((mobName, i) => (
                <Box key={i}>{mobName}</Box>
              ))}
            </Box>
          </Stack.Item>
        )}
      </Stack>
      <Box mt={1} color="label" fontSize="0.9em">
        Hint: Ctrl+Click to multi-select | Shift+Drag for box select
      </Box>
    </Section>
  );
};

const TargetItems = (props: { aiState: AIState }) => {
  const { aiState } = props;

  return (
    <>
      <LabeledList.Item
        label="Target"
        color={aiState.has_target ? 'good' : 'bad'}
      >
        {aiState.has_target
          ? `${aiState.target_name} (stat: ${aiState.target_stat})`
          : 'None'}
      </LabeledList.Item>
      {aiState.has_target && (
        <>
          <LabeledList.Item label="Distance">
            {aiState.distance_to_target !== undefined
              ? aiState.distance_to_target
              : 'N/A'}
          </LabeledList.Item>
          <LabeledList.Item
            label="Adjacent"
            color={aiState.adjacent_to_target ? 'good' : 'average'}
          >
            {aiState.adjacent_to_target ? 'Yes' : 'No'}
          </LabeledList.Item>
        </>
      )}
    </>
  );
};

const VerdantStatePanel = (props: { aiState: AIState }) => {
  const { aiState } = props;
  const worldTime = aiState.world_time;

  return (
    <Section title="AI State">
      <LabeledList>
        <TargetItems aiState={aiState} />
        <LabeledList.Item
          label="Move Destination"
          color={aiState.has_move_destination ? 'average' : 'label'}
        >
          {aiState.has_move_destination ? aiState.move_destination : 'None'}
        </LabeledList.Item>
        {aiState.has_move_destination && (
          <LabeledList.Item
            label="Dest = Target?"
            color={aiState.destination_same_as_target ? 'good' : 'bad'}
          >
            {aiState.destination_same_as_target ? 'Yes' : 'No'}
          </LabeledList.Item>
        )}
        <LabeledList.Item label="Path Length">
          {aiState.path_length}
        </LabeledList.Item>
        <LabeledList.Item
          label="Running Node"
          color={aiState.has_running_node ? 'average' : 'label'}
        >
          {aiState.has_running_node ? aiState.running_node_type : 'None'}
        </LabeledList.Item>
        <LabeledList.Item label="Active Action">
          {aiState.active_node_text || 'None'}
        </LabeledList.Item>
        <LabeledList.Item
          label="Can Think"
          color={aiState.can_think ? 'good' : 'bad'}
        >
          {aiState.can_think
            ? 'Yes'
            : `No (${(aiState.next_think_tick || 0) - worldTime} ticks)`}
        </LabeledList.Item>
        <LabeledList.Item
          label="Can Move"
          color={aiState.can_move ? 'good' : 'bad'}
        >
          {aiState.can_move
            ? 'Yes'
            : `No (${(aiState.next_move_tick || 0) - worldTime} ticks)`}
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};

const formatDiagnostic = (key: string, value: unknown) => {
  if (typeof value === 'boolean') {
    let color: string | undefined;
    if (
      key.includes('has_') ||
      key.includes('can_') ||
      key.includes('in_range') ||
      key.includes('alive') ||
      key.includes('executing')
    ) {
      color = value ? 'good' : 'bad';
    } else if (key.includes('adjacent')) {
      color = value ? 'good' : 'average';
    }
    return { text: value ? 'Yes' : 'No', color };
  }
  if (Array.isArray(value)) {
    return { text: value.join(', '), color: undefined };
  }
  if (value !== null && typeof value === 'object') {
    return { text: JSON.stringify(value), color: undefined };
  }
  return { text: String(value), color: undefined };
};

const NodeDiagnostics = (props: { node: NodeData | null }) => {
  const { node } = props;

  if (!node?.diagnostics || Object.keys(node.diagnostics).length === 0) {
    return (
      <Section title="Node Diagnostics">
        <Box p={2} textAlign="center" color="label">
          Click on a node in the tree to see diagnostics
        </Box>
      </Section>
    );
  }

  return (
    <Section title={`Diagnostics: ${node.name}`}>
      <LabeledList>
        {Object.entries(node.diagnostics).map(([key, value]) => {
          const { text, color } = formatDiagnostic(key, value);
          return (
            <LabeledList.Item key={key} label={key} color={color}>
              {text}
            </LabeledList.Item>
          );
        })}
      </LabeledList>
    </Section>
  );
};

export const BehaviorTreeDebug = () => {
  const { data } = useBackend<Data>();
  const [selectedPath, setSelectedPath] = useState<string | null>(null);
  const selectedNode = findNode(data.tree, selectedPath);

  const title = data.has_ai
    ? `BT Debug: ${data.mob_name}`
    : 'Behavior Tree Debugger';

  return (
    <Window title={title} width={1200} height={900}>
      <Window.Content scrollable>
        <Stack>
          <Stack.Item basis="50%">
            <Stack vertical>
              {data.has_ai && data.ai_state ? (
                <>
                  <Stack.Item>
                    <VerdantStatePanel aiState={data.ai_state} />
                  </Stack.Item>

                  <Stack.Item>
                    <Section title="Tree Structure">
                      {data.tree && (
                        <NodeView
                          node={data.tree}
                          path=""
                          selectedPath={selectedPath}
                          onNodeClick={setSelectedPath}
                        />
                      )}
                    </Section>
                  </Stack.Item>
                </>
              ) : (
                <Stack.Item>
                  <Section
                    title={
                      data.mob_name
                        ? `${data.mob_name}: no tree`
                        : 'No Mob Selected'
                    }
                  >
                    <Box p={2} textAlign="center">
                      <Box fontSize="1.1em" mb={1} color="label">
                        Click "Select Mob to Debug" to choose a mob
                      </Box>
                      <Box fontSize="0.9em" color="label">
                        Or spawn mobs using the panel on the right
                      </Box>
                    </Box>
                  </Section>
                </Stack.Item>
              )}
            </Stack>
          </Stack.Item>

          <Stack.Item basis="50%">
            <Stack vertical>
              {data.has_ai && (
                <Stack.Item>
                  <NodeDiagnostics node={selectedNode} />
                </Stack.Item>
              )}
              <Stack.Item>
                <SelectionPanel />
              </Stack.Item>
              <Stack.Item>
                <MobSpawner />
              </Stack.Item>
              {data.has_ai && (
                <Stack.Item>
                  <Section title="Blackboard">
                    <Box style={{ maxHeight: '300px', overflowY: 'auto' }}>
                      {(data.blackboard || []).length > 0 ? (
                        <LabeledList>
                          {data.blackboard.map((entry, i) => (
                            <LabeledList.Item key={i} label={entry.key}>
                              {entry.value}
                            </LabeledList.Item>
                          ))}
                        </LabeledList>
                      ) : (
                        <Box color="label">Empty</Box>
                      )}
                    </Box>
                  </Section>
                </Stack.Item>
              )}
            </Stack>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
