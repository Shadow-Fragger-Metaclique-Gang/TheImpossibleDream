import { type ReactNode, useEffect, useState } from 'react';
import { Button, Icon, Stack, Tooltip } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import {
  fieldLabelStyle,
  fieldRowStyle,
  fieldValueStyle,
} from '../common/parchment';
import type { HordeLobbyData, ThemeOption } from './types';

const label = (text: string) => text.charAt(0).toUpperCase() + text.slice(1);

const plural = (count: number, one: string, many: string) =>
  `${count} ${count === 1 ? one : many}`;

type Side = 'left' | 'right' | 'top';

const Tip = (props: { tip?: ReactNode; side: Side; children: ReactNode }) =>
  props.tip ? (
    <Tooltip content={props.tip} position={props.side}>
      {props.children}
    </Tooltip>
  ) : (
    props.children
  );

const Lines = (props: { lines: string[] }) => (
  <div className="HordeLobby__tip">
    {props.lines.map((line) => (
      <div key={line} className="HordeLobby__tipLine">
        {line}
      </div>
    ))}
  </div>
);

const themeTip = (theme: ThemeOption) => (
  <div className="HordeLobby__tip">
    {theme.groups.some((group) => group.units.length > 0) && (
      <div className="HordeLobby__tipHead">Unit spawns per night:</div>
    )}
    {theme.groups.map((group, index) => (
      <div key={group.title ?? index}>
        {group.title && (
          <div className="HordeLobby__tipTitle">{label(group.title)}</div>
        )}
        {group.note && <div>{group.note}</div>}
        {group.units.map((unit, row) => (
          <div key={row} className="HordeLobby__tipRow">
            <span>{unit.name}</span>
            <span className="HordeLobby__tipNight">
              {unit.night === null ? 'Mutator only' : `Night ${unit.night}`}
            </span>
          </div>
        ))}
      </div>
    ))}
  </div>
);

const nightTip = (count: number) =>
  `The horde begins attacking on night ${count + 1}.`;

type RowProps = {
  check?: boolean;
  name: string;
  note?: string;
  tip?: ReactNode;
  side: Side;
  votes: number;
  on: boolean;
  barred?: boolean;
  forced?: boolean;
  locked: boolean;
  onPick: () => void;
};

const Row = (props: RowProps) => {
  const { check, name, note, tip, side, votes, on, barred, forced, locked } =
    props;
  const { onPick } = props;
  const mark = check
    ? on
      ? 'square-check'
      : 'square-o'
    : on
      ? 'circle-dot'
      : 'circle-o';

  return (
    <Tip tip={tip} side={side}>
      <div
        className={classes([
          'HordeLobby__row',
          on && 'HordeLobby__row--on',
          barred && 'HordeLobby__row--barred',
          locked && 'HordeLobby__row--locked',
        ])}
        onClick={locked ? undefined : onPick}
      >
        <Icon className="HordeLobby__mark" name={mark} />
        <div className="HordeLobby__name">
          {name}
          {note && <span className="HordeLobby__note">{note}</span>}
        </div>
        {forced ? (
          <span className="HordeLobby__barred">Forced</span>
        ) : (
          barred && <span className="HordeLobby__barred">Barred</span>
        )}
        <span className="HordeLobby__votes">{votes}</span>
      </div>
    </Tip>
  );
};

type SegmentProps = {
  name: string;
  tip?: ReactNode;
  votes: number;
  on: boolean;
  forced: boolean;
  locked: boolean;
  onPick: () => void;
};

const Segment = (props: SegmentProps) => {
  const { name, tip, votes, on, forced, locked, onPick } = props;

  return (
    <Tip tip={tip} side="top">
      <div
        className={classes([
          'HordeLobby__segment',
          on && 'HordeLobby__segment--on',
          locked && 'HordeLobby__segment--locked',
        ])}
        onClick={locked ? undefined : onPick}
      >
        <div>{name}</div>
        <div className="HordeLobby__segmentVotes">
          {forced ? `${votes} · Forced` : votes}
        </div>
      </div>
    </Tip>
  );
};

type GroupProps = {
  title: string;
  chosen?: boolean;
  locked: boolean;
  onClear?: () => void;
  children: ReactNode;
};

const Group = (props: GroupProps) => {
  const { title, chosen, locked, onClear, children } = props;

  return (
    <div className="HordeLobby__group">
      <div className="HordeLobby__subtitle">
        <span>{title}</span>
        {onClear && chosen && !locked && (
          <Button
            icon="rotate-left"
            color="transparent"
            compact
            tooltip="No preference"
            onClick={onClear}
          />
        )}
      </div>
      {children}
    </div>
  );
};

type ColumnProps = {
  forcing: boolean;
  onForcing: (forcing: boolean) => void;
};

const VoteColumn = (props: ColumnProps) => {
  const { act, data } = useBackend<HordeLobbyData>();
  const { forced, theme_votes, mutator_votes, no_mutator } = data;
  const { forcing, onForcing } = props;
  const mine = forcing ? forced : data.mine;
  const locked = forcing ? !data.can_force : !data.can_vote;
  const send = (field: string, payload: Record<string, unknown>) =>
    forcing ? act('force', { field, ...payload }) : act(field, payload);
  const nights = Array.from({ length: data.max_nights + 1 }, (_, i) => i);

  return (
    <>
      <div className="HordeLobby__heading">
        <span className="HordeLobby__headingText">Vote</span>
        {!!data.can_force && (
          <Button.Checkbox
            compact
            checked={forcing}
            selected={forcing}
            onClick={() => onForcing(!forcing)}
          >
            Force
          </Button.Checkbox>
        )}
        <span className="HordeLobby__ballots">
          {plural(data.ballots, 'ballot', 'ballots')}
        </span>
      </div>
      <Group
        title="Theme"
        chosen={!!mine.theme}
        locked={locked}
        onClear={() => send('theme', { id: null })}
      >
        {data.themes
          .filter((theme) => theme.first)
          .map((theme) => (
            <Row
              key={theme.id}
              name={theme.name}
              tip={themeTip(theme)}
              side="right"
              votes={theme_votes[theme.id]?.votes ?? 0}
              on={mine.theme === theme.id}
              barred={!!theme_votes[theme.id]?.barred}
              forced={forced.theme === theme.id}
              locked={locked}
              onPick={() =>
                send('theme', { id: mine.theme === theme.id ? null : theme.id })
              }
            />
          ))}
      </Group>
      <Group
        title="Mutator"
        chosen={!!mine.mutator}
        locked={locked}
        onClear={() => send('mutator', { id: null })}
      >
        <Row
          name="None"
          side="right"
          votes={data.no_mutator_votes}
          on={mine.mutator === no_mutator}
          forced={forced.mutator === no_mutator}
          locked={locked}
          onPick={() =>
            send('mutator', {
              id: mine.mutator === no_mutator ? null : no_mutator,
            })
          }
        />
        {data.mutators
          .filter((mutator) => mutator.first)
          .map((mutator) => (
            <Row
              key={mutator.id}
              name={mutator.name}
              note={mutator.needs.join(', ')}
              tip={<Lines lines={mutator.effects} />}
              side="right"
              votes={mutator_votes[mutator.id]?.votes ?? 0}
              on={mine.mutator === mutator.id}
              barred={!!mutator_votes[mutator.id]?.barred}
              forced={forced.mutator === mutator.id}
              locked={locked}
              onPick={() =>
                send('mutator', {
                  id: mine.mutator === mutator.id ? null : mutator.id,
                })
              }
            />
          ))}
      </Group>
      <Group
        title="Nights before the horde"
        chosen={mine.nights !== null}
        locked={locked}
        onClear={() => send('nights', { count: null })}
      >
        <div className="HordeLobby__segments">
          {nights.map((count) => (
            <Segment
              key={count}
              name={`${count}`}
              tip={nightTip(count)}
              votes={data.night_votes[count] ?? 0}
              on={mine.nights === count}
              forced={forced.nights === count}
              locked={locked}
              onPick={() =>
                send('nights', { count: mine.nights === count ? null : count })
              }
            />
          ))}
        </div>
      </Group>
      <Group
        title="Provisions"
        chosen={!!mine.provisions}
        locked={locked}
        onClear={() => send('provisions', { level: null })}
      >
        <div className="HordeLobby__segments">
          {data.levels.map((level) => (
            <Segment
              key={level}
              name={label(level)}
              tip={<Lines lines={data.level_effects[level] ?? []} />}
              votes={data.provision_votes[level] ?? 0}
              on={mine.provisions === level}
              forced={forced.provisions === level}
              locked={locked}
              onPick={() =>
                send('provisions', {
                  level: mine.provisions === level ? null : level,
                })
              }
            />
          ))}
        </div>
      </Group>
    </>
  );
};

const clock = (data: HordeLobbyData) => {
  if (data.waiting) {
    return 'Waiting for players';
  }
  if (data.starts_in < 0) {
    return 'Start delayed';
  }
  const minutes = Math.floor(data.starts_in / 60);
  const seconds = `${data.starts_in % 60}`.padStart(2, '0');
  return `Starts in ${minutes}:${seconds}`;
};

const RestrictColumn = (props: { forcing: boolean }) => {
  const { act, data } = useBackend<HordeLobbyData>();
  const { theme_votes, mutator_votes } = data;
  const { forcing } = props;
  const locked = forcing ? !data.can_force : !data.can_vote;
  const send = (field: string, id: string) =>
    forcing ? act('force', { field, id }) : act(field, { id });

  return (
    <>
      <div className="HordeLobby__heading">
        <span className="HordeLobby__headingText">Restrict</span>
        {!data.closed && (
          <span className="HordeLobby__ballots">{clock(data)}</span>
        )}
      </div>
      <Group title="Themes" locked={locked}>
        {data.themes.map((theme) => (
          <Row
            key={theme.id}
            check
            name={theme.name}
            tip={themeTip(theme)}
            side="left"
            votes={theme_votes[theme.id]?.bars ?? 0}
            on={
              forcing
                ? !!theme_votes[theme.id]?.bar_forced
                : !!theme_votes[theme.id]?.bar_mine
            }
            barred={!!theme_votes[theme.id]?.barred}
            forced={!!theme_votes[theme.id]?.bar_forced}
            locked={locked}
            onPick={() => send('bar_theme', theme.id)}
          />
        ))}
      </Group>
      <Group title="Mutators" locked={locked}>
        {data.mutators.map((mutator) => (
          <Row
            key={mutator.id}
            check
            name={mutator.name}
            tip={<Lines lines={mutator.effects} />}
            side="left"
            votes={mutator_votes[mutator.id]?.bars ?? 0}
            on={
              forcing
                ? !!mutator_votes[mutator.id]?.bar_forced
                : !!mutator_votes[mutator.id]?.bar_mine
            }
            barred={!!mutator_votes[mutator.id]?.barred}
            forced={!!mutator_votes[mutator.id]?.bar_forced}
            locked={locked}
            onPick={() => send('bar_mutator', mutator.id)}
          />
        ))}
      </Group>
    </>
  );
};

const Field = (props: { name: string; value: string }) => (
  <div style={fieldRowStyle}>
    <div style={{ ...fieldLabelStyle, flexBasis: '12rem' }}>{props.name}</div>
    <div style={fieldValueStyle}>{props.value}</div>
  </div>
);

const Result = () => {
  const { data } = useBackend<HordeLobbyData>();
  const { outcome } = data;
  if (!outcome) {
    return null;
  }
  const barred = [...outcome.barred_themes, ...outcome.barred_mutators];

  return (
    <div className="HordeLobby__result">
      <div className="HordeLobby__heading">
        <span className="HordeLobby__headingText">Result</span>
      </div>
      <Field name="Theme" value={outcome.theme ?? 'Random'} />
      <Field name="Mutator" value={outcome.mutator ?? 'Random'} />
      <Field name="Nights before the horde" value={`${outcome.nights}`} />
      <Field name="Provisions" value={label(outcome.provisions)} />
      <Field name="Barred" value={barred.length ? barred.join(', ') : 'None'} />
    </div>
  );
};

const ROW_HEIGHT = 25;
const VOTE_FIXED_HEIGHT = 262;
const RESTRICT_FIXED_HEIGHT = 189;
const FRAME_HEIGHT = 56;
const RESULT_HEIGHT = 166;

const startHeight = (data: HordeLobbyData) => {
  const voteRows =
    data.themes.filter((theme) => theme.first).length +
    data.mutators.filter((mutator) => mutator.first).length +
    1;
  const restrictRows = data.themes.length + data.mutators.length;
  return (
    FRAME_HEIGHT +
    Math.max(
      VOTE_FIXED_HEIGHT + ROW_HEIGHT * voteRows,
      RESTRICT_FIXED_HEIGHT + ROW_HEIGHT * restrictRows,
    ) +
    (data.closed ? RESULT_HEIGHT : 0)
  );
};

export const HordeLobby = () => {
  const { data, config } = useBackend<HordeLobbyData>();
  const [wanted, setForcing] = useState(false);
  const forcing = wanted && !!data.can_force;
  const [height, setHeight] = useState(() => startHeight(data));
  const rows = data.themes.length + data.mutators.length;
  useEffect(() => {
    let cancelled = false;
    const fitHeight = () => {
      if (cancelled) return;
      const overflow = Math.max(
        0,
        ...Array.from(
          document.querySelectorAll<HTMLElement>('.HordeLobby__column'),
          (column) =>
            column.offsetHeight
              ? ((column.scrollHeight - column.clientHeight) *
                  column.getBoundingClientRect().height) /
                column.offsetHeight
              : 0,
        ),
      );
      if (overflow <= 0) return;
      const scale = config.window.scale ? 1 : window.devicePixelRatio;
      const wanted = Math.ceil((window.innerHeight + overflow) * scale);
      setHeight((current) => Math.max(current, wanted));
    };
    const frame = requestAnimationFrame(fitHeight);
    document.fonts.ready.then(fitHeight);
    return () => {
      cancelled = true;
      cancelAnimationFrame(frame);
    };
  }, [rows, data.closed, config.window.scale, height]);

  return (
    <Window title="Horde Vote" width={660} height={height} theme="parchment">
      <Window.Content className="HordeLobby">
        <Stack fill vertical>
          {!!data.closed && (
            <Stack.Item>
              <Result />
            </Stack.Item>
          )}
          <Stack.Item grow style={{ minHeight: 0 }}>
            <Stack fill>
              <Stack.Item grow basis={0} className="HordeLobby__column">
                <VoteColumn forcing={forcing} onForcing={setForcing} />
              </Stack.Item>
              <Stack.Item className="HordeLobby__rule" />
              <Stack.Item grow basis={0} className="HordeLobby__column">
                <RestrictColumn forcing={forcing} />
              </Stack.Item>
            </Stack>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
