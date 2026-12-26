import type { ReactNode } from 'react';
import {
  Box,
  Button,
  Collapsible,
  Dropdown,
  LabeledList,
  Section,
  Slider,
  Stack,
  Table,
  Tooltip,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type FluidRow = { name: string; path: string; color: string };
type VolumeRow = { name: string; color: string; amount: number };
type PoolRow = {
  x: number;
  y: number;
  z: number;
  count: number;
  total: number;
  avg: number;
};
type EndpointRow = {
  x: number;
  y: number;
  z: number;
  rate: number;
  liquid: string | null;
  depth: number;
};

type CellData = {
  x: number;
  y: number;
  z: number;
  turf_type: string;
  depth: number;
  band: string;
  vis_band: string;
  synced: boolean;
  source_rate: number;
  source_liquid: string;
  sink_rate: number;
  basin_level: number;
  basin_liquid: string;
  flow_dir: string;
  doused: boolean;
  reactive: boolean;
  current: boolean;
  tier: number;
  wetness: number;
  max_wetness: number;
  absorption: number;
  volumes: VolumeRow[];
};

type PoolStats = {
  count: number;
  total: number;
  avg: number;
  min: number;
  max: number;
  dominant: string;
  sampled: number;
};

type Data = {
  engine: {
    ready: boolean;
    library: string | null;
    mass?: number;
    mass_delta: number;
    drained?: number;
    deficit?: number;
    active?: number;
    sleeping?: number;
    staged?: number;
    mats: number;
    pending_mats: number;
    backlog: number;
    pending_edits: number;
    wet: number;
    reactive: number;
    currents: number;
    sources: number;
    sinks: number;
  };
  fluids: FluidRow[];
  tool: string;
  paint_mode: string;
  brush_size: number;
  brush_str: number;
  sel_fluid: string;
  overlay_on: boolean;
  overlay_range: number;
  flow_dir_choice: number;
  flow_apply_mode: string;
  flow_selected: number;
  flow_capped: boolean;
  cell: CellData | null;
  pool: PoolStats | null;
  pools: PoolRow[];
  pool_count: number;
  source_list: EndpointRow[];
  source_total: number;
  sink_list: EndpointRow[];
  sink_total: number;
};

const C = {
  bgControl: '#25252e',
  borderSubtle: '#2a2a35',
  textMuted: '#b0b0b8',
  accentBg: '#3d3770',
  accentLight: '#8878c8',
  water: '#5096ff',
  success: '#5fdc80',
  error: '#ff6868',
  warning: '#ffe640',
};

const SelectCellIcon = () => (
  <svg width="20" height="20" viewBox="0 0 64 64" fill="none">
    <rect
      x="10"
      y="10"
      width="36"
      height="36"
      rx="5"
      stroke="#9aa2b1"
      strokeWidth="4"
    />
    <path
      d="M22 10V46M34 10V46M10 22H46M10 34H46"
      stroke="#6B7280"
      strokeWidth="4"
    />
    <rect
      x="22"
      y="22"
      width="12"
      height="12"
      rx="2"
      fill="#6366F1"
      opacity="0.4"
      stroke="#6366F1"
      strokeWidth="4"
    />
    <path
      d="M39 39L55 45L48 49L44 57L39 39Z"
      fill="#FFFFFF"
      stroke="#1F2937"
      strokeWidth="4"
    />
  </svg>
);

const DropletIcon = () => (
  <svg width="20" height="20" viewBox="0 0 64 64" fill="none">
    <path
      d="M32 7C32 7 17 25 17 39C17 48 23.7 55 32 55C40.3 55 47 48 47 39C47 25 32 7 32 7Z"
      fill="#2563EB"
      opacity="0.45"
      stroke="#9aa2b1"
      strokeLinecap="round"
      strokeLinejoin="round"
      strokeWidth="4"
    />
    <path
      d="M32 35V49M25 42H39"
      stroke="#22C55E"
      strokeLinecap="round"
      strokeLinejoin="round"
      strokeWidth="4"
    />
  </svg>
);

const FlowIcon = () => (
  <svg width="20" height="20" viewBox="0 0 64 64" fill="none">
    <path
      d="M8 22 Q20 14 32 22 Q44 30 56 22"
      stroke="#5096ff"
      strokeLinecap="round"
      strokeWidth="5"
    />
    <path
      d="M8 34 Q20 26 32 34 Q44 42 56 34"
      stroke="#50c8ff"
      strokeLinecap="round"
      strokeWidth="5"
    />
    <path
      d="M40 44L58 50L50 54L46 62L40 44Z"
      fill="#FFFFFF"
      stroke="#1F2937"
      strokeWidth="3"
    />
  </svg>
);

const RailButton = (props: {
  active?: boolean;
  tooltip: string;
  onClick: () => void;
  children: ReactNode;
}) => (
  <Tooltip content={props.tooltip} position="right">
    <Box
      p={0.6}
      mb={0.5}
      textAlign="center"
      style={{
        backgroundColor: props.active ? C.accentBg : C.bgControl,
        border: `1px solid ${props.active ? C.accentLight : '#34343f'}`,
        borderRadius: '3px',
        cursor: 'pointer',
        lineHeight: '0',
      }}
      onClick={props.onClick}
    >
      {props.children}
    </Box>
  </Tooltip>
);

const Pill = (props: { label: string; value: ReactNode; color?: string }) => (
  <Box
    inline
    mr={0.5}
    mb={0.5}
    px={0.7}
    py={0.3}
    style={{
      backgroundColor: C.bgControl,
      border: `1px solid ${C.borderSubtle}`,
      borderRadius: '3px',
      fontSize: '11px',
    }}
  >
    <Box inline style={{ color: C.textMuted }}>
      {props.label}{' '}
    </Box>
    <Box inline bold style={{ color: props.color || '#e0e0e0' }}>
      {props.value ?? '?'}
    </Box>
  </Box>
);

const Swatch = (props: { color: string }) => (
  <Box
    inline
    mr={0.4}
    width="10px"
    height="10px"
    style={{
      backgroundColor: props.color,
      border: '1px solid #11161f',
      verticalAlign: 'middle',
    }}
  />
);

const EndpointTable = (props: {
  rows: EndpointRow[];
  sign: string;
  color: string;
  onJump: (row: EndpointRow) => void;
}) => (
  <Table>
    {props.rows.map((s) => (
      <Table.Row key={`${s.x},${s.y},${s.z}`}>
        <Table.Cell>
          ({s.x}, {s.y}, {s.z})
        </Table.Cell>
        <Table.Cell style={{ color: props.color }}>
          {props.sign}
          {s.rate}
        </Table.Cell>
        <Table.Cell>{s.liquid}</Table.Cell>
        <Table.Cell>{s.depth}</Table.Cell>
        <Table.Cell>
          <Button onClick={() => props.onJump(s)}>Jump</Button>
        </Table.Cell>
      </Table.Row>
    ))}
  </Table>
);

export const LiquidDebug = () => {
  const { act, data } = useBackend<Data>();
  const {
    engine,
    fluids = [],
    tool,
    paint_mode,
    brush_size,
    brush_str,
    sel_fluid,
    overlay_on,
    overlay_range,
    cell,
    pool,
    pools = [],
    pool_count,
    source_list = [],
    source_total,
    sink_list = [],
    sink_total,
  } = data;

  const paintActive = tool === 'paint';
  const flowActive = tool === 'flow';
  const currentFluid = fluids.find((f) => f.path === sel_fluid);
  const jump = (row: { x: number; y: number; z: number }) =>
    act('jump_to', { x: row.x, y: row.y, z: row.z });

  const DirButton = (dprops: { dir: number; glyph: string }) => (
    <Button
      selected={data.flow_dir_choice === dprops.dir}
      onClick={() => act('set_flow_dir_choice', { value: dprops.dir })}
      style={{ width: '26px', textAlign: 'center' }}
    >
      {dprops.glyph}
    </Button>
  );

  const ModeButton = (mprops: {
    mode: string;
    label: string;
    tooltip?: string;
    color?: string;
  }) => {
    const button = (
      <Button
        selected={paint_mode === mprops.mode}
        onClick={() => act('set_paint_mode', { mode: mprops.mode })}
      >
        <Box
          inline
          style={{
            color: paint_mode === mprops.mode ? undefined : mprops.color,
          }}
        >
          {mprops.label}
        </Box>
      </Button>
    );
    return mprops.tooltip ? (
      <Tooltip content={mprops.tooltip}>{button}</Tooltip>
    ) : (
      button
    );
  };

  return (
    <Window title="Liquid Debug" width={480} height={760}>
      <Window.Content scrollable>
        <Stack fill>
          <Stack.Item>
            <Box width="34px">
              <RailButton
                active={tool === 'inspect'}
                tooltip="Inspect: click a turf to examine its cell. Right-click to exit."
                onClick={() =>
                  act('set_tool', {
                    tool: tool === 'inspect' ? 'none' : 'inspect',
                  })
                }
              >
                <SelectCellIcon />
              </RailButton>
              <RailButton
                active={paintActive}
                tooltip="Paint liquid: click or drag on the map. Right-click to exit."
                onClick={() =>
                  act('set_tool', { tool: paintActive ? 'none' : 'paint' })
                }
              >
                <DropletIcon />
              </RailButton>
              <RailButton
                active={flowActive}
                tooltip="Flow direction: brush-paint flow, or select a whole water body and redirect it. Right-click to exit."
                onClick={() =>
                  act('set_tool', { tool: flowActive ? 'none' : 'flow' })
                }
              >
                <FlowIcon />
              </RailButton>
              <Box mb={0.5} style={{ borderBottom: '1px solid #34343f' }} />
              <RailButton
                active={!!overlay_on}
                tooltip="Toggle the depth maptext overlay around you"
                onClick={() => act('toggle_overlay')}
              >
                <Box
                  bold
                  style={{
                    color: overlay_on ? '#fff' : C.textMuted,
                    fontSize: '11px',
                    lineHeight: '20px',
                  }}
                >
                  123
                </Box>
              </RailButton>
            </Box>
          </Stack.Item>

          <Stack.Item grow>
            <Section
              title="Brush"
              style={{ opacity: paintActive ? undefined : '0.55' }}
            >
              <LabeledList>
                <LabeledList.Item label="Liquid">
                  <Tooltip content="Basin turfs (mapped water, hazard pools) hold their level, so liquid painting skips them">
                    <Box inline>
                      <ModeButton mode="add" label="Add" />
                      <ModeButton mode="erase" label="Erase" />
                      <ModeButton mode="set" label="Set" />
                      <ModeButton mode="clear" label="Clear" />
                    </Box>
                  </Tooltip>
                </LabeledList.Item>
                <LabeledList.Item label="Turf">
                  <ModeButton
                    mode="source"
                    label="Source"
                    color={C.success}
                    tooltip="Make turfs produce the selected liquid; Str = units per tick"
                  />
                  <ModeButton
                    mode="sink"
                    label="Sink"
                    color={C.error}
                    tooltip="Make turfs absorb liquid; Str = units per tick"
                  />
                  <ModeButton
                    mode="endpoint_clear"
                    label="Neither"
                    tooltip="Strip source and sink from painted turfs"
                  />
                </LabeledList.Item>
                <LabeledList.Item label="Type">
                  <Swatch color={currentFluid?.color || C.water} />
                  <Dropdown
                    width="12em"
                    selected={sel_fluid}
                    displayText={currentFluid?.name || sel_fluid}
                    options={fluids.map((f) => ({
                      displayText: f.name,
                      value: f.path,
                    }))}
                    onSelected={(value) => act('set_fluid', { path: value })}
                  />
                </LabeledList.Item>
                <LabeledList.Item label="Size">
                  <Slider
                    value={brush_size}
                    minValue={0}
                    maxValue={6}
                    step={1}
                    onChange={(e, value) => act('set_brush_size', { value })}
                  />
                </LabeledList.Item>
                <LabeledList.Item label="Str">
                  <Slider
                    value={brush_str}
                    minValue={1}
                    maxValue={100}
                    step={1}
                    onChange={(e, value) => act('set_brush_str', { value })}
                  />
                </LabeledList.Item>
              </LabeledList>
            </Section>

            <Section
              title="Flow"
              style={{ opacity: flowActive ? undefined : '0.55' }}
            >
              <LabeledList>
                <LabeledList.Item label="Mode">
                  <Button
                    selected={data.flow_apply_mode === 'brush'}
                    onClick={() => act('set_flow_mode', { mode: 'brush' })}
                  >
                    Brush
                  </Button>
                  <Button
                    selected={data.flow_apply_mode === 'body'}
                    onClick={() => act('set_flow_mode', { mode: 'body' })}
                  >
                    Body
                  </Button>
                </LabeledList.Item>
                <LabeledList.Item label="Direction">
                  <Box>
                    <DirButton dir={9} glyph="↖" />
                    <DirButton dir={1} glyph="↑" />
                    <DirButton dir={5} glyph="↗" />
                  </Box>
                  <Box>
                    <DirButton dir={8} glyph="←" />
                    <DirButton dir={0} glyph="∅" />
                    <DirButton dir={4} glyph="→" />
                  </Box>
                  <Box>
                    <DirButton dir={10} glyph="↙" />
                    <DirButton dir={2} glyph="↓" />
                    <DirButton dir={6} glyph="↘" />
                  </Box>
                </LabeledList.Item>
                {data.flow_apply_mode === 'body' && (
                  <LabeledList.Item label="Body">
                    <Pill
                      label="selected"
                      value={data.flow_selected}
                      color={data.flow_selected ? C.accentLight : C.textMuted}
                    />
                    <Button
                      disabled={!data.flow_selected}
                      onClick={() => act('flow_apply')}
                    >
                      Apply
                    </Button>
                    <Button
                      disabled={!data.flow_selected}
                      onClick={() => act('flow_deselect')}
                    >
                      Deselect
                    </Button>
                    {!!data.flow_capped && (
                      <Box style={{ color: C.warning, fontSize: '11px' }}>
                        Selection capped: the body is larger than the visit
                        budget.
                      </Box>
                    )}
                  </LabeledList.Item>
                )}
              </LabeledList>
            </Section>

            <Section title="Simulation">
              {engine.ready ? (
                <>
                  <Pill label="mass" value={engine.mass} color={C.water} />
                  <Pill
                    label="Δ"
                    value={engine.mass_delta}
                    color={
                      engine.mass_delta > 0
                        ? C.success
                        : engine.mass_delta < 0
                          ? C.error
                          : C.textMuted
                    }
                  />
                  <Pill label="drained" value={engine.drained} />
                  <Pill
                    label="deficit"
                    value={engine.deficit}
                    color={engine.deficit ? C.error : undefined}
                  />
                  <Pill label="active" value={engine.active} />
                  <Pill label="sleeping" value={engine.sleeping} />
                  <Pill label="staged" value={engine.staged} />
                </>
              ) : (
                <Pill
                  label="engine"
                  value={engine.library ? 'offline' : 'no library'}
                  color={C.error}
                />
              )}
              <Pill label="liquids" value={engine.mats} />
              {!!engine.pending_mats && (
                <Pill
                  label="registering"
                  value={engine.pending_mats}
                  color={C.warning}
                />
              )}
              <Pill label="backlog" value={engine.backlog} />
              <Pill label="buffered" value={engine.pending_edits} />
              <Pill label="wet" value={engine.wet} />
              <Pill label="reactive" value={engine.reactive} />
              <Pill label="currents" value={engine.currents} />
              <Pill label="sources" value={engine.sources} color={C.success} />
              <Pill label="sinks" value={engine.sinks} color={C.error} />
              <Box mt={0.5}>
                <LabeledList>
                  <LabeledList.Item label="Overlay range">
                    <Slider
                      value={overlay_range}
                      minValue={4}
                      maxValue={20}
                      step={1}
                      onChange={(e, value) =>
                        act('set_overlay_range', { value })
                      }
                    />
                  </LabeledList.Item>
                </LabeledList>
              </Box>
            </Section>

            <Section
              title="Cell"
              buttons={
                <>
                  <Button onClick={() => act('inspect_here')}>Here</Button>
                  <Button
                    disabled={!cell}
                    onClick={() => act('jump_to_selected')}
                  >
                    Jump
                  </Button>
                  <Button
                    disabled={!cell}
                    onClick={() => act('add_to_cell', { amount: brush_str })}
                  >
                    +{brush_str}
                  </Button>
                  <Button.Confirm
                    disabled={!cell}
                    onClick={() => act('clear_cell')}
                  >
                    Clear
                  </Button.Confirm>
                </>
              }
            >
              {cell ? (
                <LabeledList>
                  <LabeledList.Item label="Turf">
                    ({cell.x}, {cell.y}, {cell.z}){' '}
                    <Box inline style={{ color: C.textMuted }}>
                      {cell.turf_type}
                    </Box>
                  </LabeledList.Item>
                  <LabeledList.Item label="Depth">
                    <Box inline bold style={{ color: C.water }}>
                      {cell.depth}
                    </Box>{' '}
                    ({cell.band}
                    {cell.vis_band !== cell.band && `, shown ${cell.vis_band}`})
                    {!cell.synced && ' · not yet reported'}
                  </LabeledList.Item>
                  {cell.volumes.map((v) => (
                    <LabeledList.Item key={v.name} label={v.name}>
                      <Swatch color={v.color} />
                      {v.amount}
                    </LabeledList.Item>
                  ))}
                  <LabeledList.Item label="Flags">
                    {!!cell.source_rate && (
                      <Box inline mr={1} style={{ color: C.success }}>
                        source {cell.source_liquid} +{cell.source_rate}
                      </Box>
                    )}
                    {!!cell.sink_rate && (
                      <Box inline mr={1} style={{ color: C.error }}>
                        sink -{cell.sink_rate}
                      </Box>
                    )}
                    {!!cell.basin_level && (
                      <Box inline mr={1} style={{ color: C.water }}>
                        basin {cell.basin_liquid} ={cell.basin_level}
                      </Box>
                    )}
                    {!!cell.doused && (
                      <Box inline mr={1} style={{ color: C.water }}>
                        doused
                      </Box>
                    )}
                    {!!cell.reactive && (
                      <Box inline mr={1} style={{ color: C.warning }}>
                        reactive
                      </Box>
                    )}
                    {!!cell.current && (
                      <Box inline mr={1} style={{ color: C.accentLight }}>
                        current
                      </Box>
                    )}
                  </LabeledList.Item>
                  <LabeledList.Item label="Flow">
                    {cell.flow_dir} · tier {cell.tier}
                  </LabeledList.Item>
                  <LabeledList.Item label="Ground">
                    wetness {cell.wetness}/{cell.max_wetness} · absorbs{' '}
                    {cell.absorption}
                  </LabeledList.Item>
                </LabeledList>
              ) : (
                <Box style={{ color: C.textMuted }}>
                  No cell selected. Use Inspect and click a turf, or press Here.
                </Box>
              )}
            </Section>

            <Section
              title="Pool"
              buttons={
                <>
                  <Button disabled={!cell} onClick={() => act('analyze_pool')}>
                    Analyze
                  </Button>
                  <Button
                    disabled={!cell}
                    onClick={() => act('highlight_pool')}
                  >
                    Highlight
                  </Button>
                </>
              }
            >
              {pool ? (
                <>
                  <Pill label="turfs" value={pool.count} />
                  <Pill label="total" value={pool.total} color={C.water} />
                  <Pill label="avg" value={pool.avg} />
                  <Pill label="min" value={pool.min} />
                  <Pill label="max" value={pool.max} />
                  <Pill label="dominant" value={pool.dominant} />
                  {pool.sampled < pool.count && (
                    <Pill
                      label="types from"
                      value={`${pool.sampled} turfs`}
                      color={C.warning}
                    />
                  )}
                </>
              ) : (
                <Box style={{ color: C.textMuted }}>
                  Select a cell, then Analyze.
                </Box>
              )}
            </Section>

            <Section
              title={pool_count ? `Top Pools (of ${pool_count})` : 'Top Pools'}
              buttons={<Button onClick={() => act('scan_pools')}>Scan</Button>}
            >
              {pools.length ? (
                <Table>
                  <Table.Row header>
                    <Table.Cell>Root</Table.Cell>
                    <Table.Cell>Turfs</Table.Cell>
                    <Table.Cell>Total</Table.Cell>
                    <Table.Cell>Avg</Table.Cell>
                    <Table.Cell />
                  </Table.Row>
                  {pools.map((p) => (
                    <Table.Row key={`${p.x},${p.y},${p.z}`}>
                      <Table.Cell>
                        ({p.x}, {p.y}, {p.z})
                      </Table.Cell>
                      <Table.Cell>{p.count}</Table.Cell>
                      <Table.Cell style={{ color: C.water }}>
                        {p.total}
                      </Table.Cell>
                      <Table.Cell>{p.avg}</Table.Cell>
                      <Table.Cell>
                        <Button
                          onClick={() =>
                            act('select_pool', { x: p.x, y: p.y, z: p.z })
                          }
                        >
                          Select
                        </Button>
                        <Button onClick={() => jump(p)}>Jump</Button>
                      </Table.Cell>
                    </Table.Row>
                  ))}
                </Table>
              ) : (
                <Box style={{ color: C.textMuted }}>
                  Press Scan to list pools by volume.
                </Box>
              )}
            </Section>

            <Collapsible title={`Sources (${source_total})`}>
              <EndpointTable
                rows={source_list}
                sign="+"
                color={C.success}
                onJump={jump}
              />
            </Collapsible>
            <Collapsible title={`Sinks (${sink_total})`}>
              <EndpointTable
                rows={sink_list}
                sign="-"
                color={C.error}
                onJump={jump}
              />
            </Collapsible>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
