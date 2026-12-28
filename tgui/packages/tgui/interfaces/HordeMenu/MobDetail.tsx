import { useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Icon,
  LabeledList,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import { INK_FAINT, SEAL_AMBER, SEAL_RED } from '../common/parchment';
import { BodyDiagram } from './BodyDiagram';
import { healthColor, Meter, moodOf } from './common';
import type { Detail, HordeMenuData, Wound } from './types';

const STATES = ['Conscious', 'Barely conscious', 'Unconscious', 'Dead'];

const WoundLine = (props: { wound: Wound; place?: string }) => {
  const { wound, place } = props;

  return (
    <Box
      className={`HordeMenu__wound ${
        wound.critical ? 'HordeMenu__wound--critical' : ''
      }`}
    >
      <Icon name={wound.critical ? 'triangle-exclamation' : 'droplet'} />{' '}
      {place ? `${place}: ` : ''}
      {wound.name}
      {wound.count > 1 && ` ×${wound.count}`}
      {!!wound.mortal && ' · mortal'}
      {!!wound.internal && ' · internal'}
      {wound.bleed > 0 && (
        <span className="HordeMenu__woundBleed">{wound.bleed}/s</span>
      )}
    </Box>
  );
};

const OrderBar = (props: { amount: number }) => {
  const { act, data } = useBackend<HordeMenuData>();
  const { click_mode, hold_on_arrival, mobs, players } = data;
  const { amount } = props;
  const armed = click_mode === 'order';
  const ordered = mobs.some((mob) => mob.selected && mob.ordered);

  return (
    <Stack vertical>
      <Stack.Item>
        <Button
          fluid
          icon="location-crosshairs"
          className={armed ? 'HordeMenu__armed' : 'HordeMenu__orderButton'}
          textAlign="center"
          selected={armed}
          onClick={() => act('arm', { mode: 'order' })}
        >
          {armed
            ? 'Click a tile to move there, or a mob to attack it'
            : `Give ${amount > 1 ? `all ${amount}` : 'it'} an order`}
        </Button>
      </Stack.Item>
      <Stack.Item>
        <Stack>
          <Stack.Item grow>
            <Dropdown
              width="100%"
              icon="khanda"
              selected={null}
              displayText="Attack a player..."
              disabled={!players.length}
              options={players.map((player) => ({
                value: player.ref,
                displayText: `${player.name} (${player.ckey})`,
              }))}
              onSelected={(ref) =>
                act('order_player', { ref, scope: 'selected' })
              }
            />
          </Stack.Item>
          <Stack.Item>
            <Button.Checkbox
              checked={!!hold_on_arrival}
              tooltip="Guard after arrival"
              onClick={() => act('toggle_hold')}
            >
              Hold on arrival
            </Button.Checkbox>
          </Stack.Item>
          <Stack.Item>
            <Button
              icon="link-slash"
              disabled={!ordered}
              tooltip="Drop orders and rejoin the horde"
              onClick={() => act('release', { scope: 'selected' })}
            >
              Release
            </Button>
          </Stack.Item>
        </Stack>
      </Stack.Item>
    </Stack>
  );
};

const Actions = (props: { detail: Detail }) => {
  const { act } = useBackend<HordeMenuData>();
  const { detail } = props;

  return (
    <div className="HordeMenu__actions">
      <Button icon="eye" onClick={() => act('follow', { ref: detail.ref })}>
        Follow
      </Button>
      <Button icon="arrows-to-circle" onClick={() => act('bring')}>
        Bring
      </Button>
      <Button
        icon="snowflake"
        selected={!!detail.frozen}
        onClick={() => act('freeze', { on: !detail.frozen })}
      >
        {detail.frozen ? 'Thaw' : 'Freeze'}
      </Button>
      <Button
        icon="person-running"
        onClick={() => act('rout', { scope: 'selected' })}
      >
        Rout
      </Button>
      <Button icon="heart" onClick={() => act('heal')}>
        Heal
      </Button>
      <Button.Confirm
        icon="skull"
        color="bad"
        onClick={() => act('slay', { scope: 'selected' })}
      >
        Slay
      </Button.Confirm>
      <Button.Confirm
        icon="trash"
        color="bad"
        onClick={() => act('remove', { scope: 'selected' })}
      >
        Remove
      </Button.Confirm>
      <Button icon="code" onClick={() => act('inspect', { ref: detail.ref })}>
        Variables
      </Button>
      <Button icon="diagram-project" onClick={() => act('debug_tree')}>
        AI tree
      </Button>
    </div>
  );
};

const Vitals = (props: { detail: Detail }) => {
  const { detail } = props;
  const { blood_lost, bleed_rate, pain, pain_limit } = detail;

  return (
    <LabeledList>
      <LabeledList.Item label="State">
        {STATES[detail.stat] ?? detail.stat}
      </LabeledList.Item>
      <LabeledList.Item label="Blood lost">
        {blood_lost === null ? (
          <Box color="label">Bloodless</Box>
        ) : (
          <Meter share={blood_lost} color={SEAL_RED} label={`${blood_lost}%`} />
        )}
      </LabeledList.Item>
      {blood_lost !== null && (
        <LabeledList.Item
          label="Bleeding"
          color={bleed_rate > 0 ? SEAL_RED : undefined}
        >
          {bleed_rate > 0 ? `${bleed_rate} per second` : 'None'}
        </LabeledList.Item>
      )}
      {pain !== undefined && !!pain_limit && (
        <LabeledList.Item label="Pain">
          <Meter
            share={(pain / pain_limit) * 100}
            color={SEAL_AMBER}
            label={`${Math.round(pain)} / ${pain_limit}`}
          />
        </LabeledList.Item>
      )}
      {detail.max_hp !== undefined && (
        <LabeledList.Item label="Hit points">
          {detail.hp} / {detail.max_hp}
        </LabeledList.Item>
      )}
      <LabeledList.Item label="Target">
        {detail.target
          ? `${detail.target}, ${detail.target_distance} tiles`
          : 'None'}
      </LabeledList.Item>
      <LabeledList.Item label="Holding">
        {detail.held ?? 'Nothing'}
      </LabeledList.Item>
      <LabeledList.Item label="Thinking">
        {detail.thought ?? 'Nothing'}
        {detail.path_left > 0 && `, ${detail.path_left} steps to go`}
      </LabeledList.Item>
      <LabeledList.Item label="Where">{detail.area}</LabeledList.Item>
      <LabeledList.Item label="Threat cost">{detail.cost} TP</LabeledList.Item>
    </LabeledList>
  );
};

const Limbs = (props: { detail: Detail }) => {
  const { detail } = props;
  const limbs = detail.limbs ?? [];
  const missing = detail.missing ?? [];
  const [picked, setPicked] = useState<string | null>(null);
  const shown = picked ? limbs.filter((limb) => limb.zone === picked) : limbs;
  const wounds = shown.flatMap((limb) =>
    limb.wounds.map((wound) => ({ wound, place: limb.name })),
  );
  wounds.sort((a, b) => Number(b.wound.critical) - Number(a.wound.critical));

  return (
    <Stack>
      <Stack.Item>
        <BodyDiagram
          limbs={limbs}
          missing={missing}
          picked={picked}
          onPick={(zone) => setPicked(zone === picked ? null : zone)}
        />
      </Stack.Item>
      <Stack.Item grow>
        <table className="HordeMenu__limbs">
          <thead>
            <tr>
              <th>Limb</th>
              <th>Brute</th>
              <th>Burn</th>
              <th>Left</th>
            </tr>
          </thead>
          <tbody>
            {limbs.map((limb) => {
              const left = Math.max(
                0,
                100 - ((limb.brute + limb.burn) / (limb.max || 1)) * 100,
              );
              return (
                <tr
                  key={limb.zone}
                  className={
                    picked === limb.zone ? 'HordeMenu__limbRow--on' : ''
                  }
                  onClick={() =>
                    setPicked(limb.zone === picked ? null : limb.zone)
                  }
                >
                  <td>
                    {limb.name}
                    {!!limb.disabled && (
                      <Icon name="ban" color={SEAL_RED} ml={0.5} />
                    )}
                  </td>
                  <td>{limb.brute || '·'}</td>
                  <td>{limb.burn || '·'}</td>
                  <td>
                    <Meter
                      slim
                      share={left}
                      color={healthColor(left)}
                      label={`${Math.round(left)}%`}
                    />
                  </td>
                </tr>
              );
            })}
            {missing.map((zone) => (
              <tr key={zone} className="HordeMenu__limbRow--gone">
                <td>{zone.replace('l_', 'left ').replace('r_', 'right ')}</td>
                <td colSpan={3}>Severed</td>
              </tr>
            ))}
          </tbody>
        </table>
        <Box mt={1}>
          {wounds.length ? (
            wounds.map(({ wound, place }, index) => (
              <WoundLine
                key={`${place}${wound.name}${index}`}
                wound={wound}
                place={place}
              />
            ))
          ) : (
            <Box color="label">No wounds</Box>
          )}
        </Box>
      </Stack.Item>
    </Stack>
  );
};

export const MobDetail = () => {
  const { act, data } = useBackend<HordeMenuData>();
  const { click_mode, detail, mobs } = data;
  const amount = mobs.filter((mob) => mob.selected).length;

  if (!detail) {
    return (
      <Section fill title="Nobody selected">
        <Stack fill vertical align="center" justify="center">
          <Stack.Item>
            <Icon name="crosshairs" size={4} color={INK_FAINT} />
          </Stack.Item>
          <Stack.Item color="label" textAlign="center">
            Select a mob to see its details here. Hold control to select
            multiple mobs.
          </Stack.Item>
          <Stack.Item>
            <Button
              icon="hand-pointer"
              selected={click_mode === 'pick'}
              onClick={() => act('arm', { mode: 'pick' })}
            >
              {click_mode === 'pick' ? 'Click' : 'Pick'}
            </Button>
          </Stack.Item>
        </Stack>
      </Section>
    );
  }

  const mood = moodOf(detail.mood);

  return (
    <Section
      fill
      scrollable
      title={
        <>
          {detail.name}
          {amount > 1 && (
            <span className="HordeMenu__muted"> and {amount - 1} more</span>
          )}
        </>
      }
      buttons={
        <Button
          icon="xmark"
          color="transparent"
          onClick={() => act('clear_selection')}
        />
      }
    >
      <Stack vertical>
        <Stack.Item>
          <Meter
            share={detail.health}
            color={healthColor(detail.health)}
            label={`${detail.health}% health`}
          />
          <Box className="HordeMenu__task" style={{ color: mood.color }}>
            <Icon name={mood.icon} /> {detail.task}
            {detail.issuer && (
              <span className="HordeMenu__muted"> by {detail.issuer}</span>
            )}
          </Box>
        </Stack.Item>
        <Stack.Item>
          <OrderBar amount={amount} />
        </Stack.Item>
        <Stack.Item>
          <Actions detail={detail} />
        </Stack.Item>
        <Stack.Divider />
        {detail.limbs && (
          <>
            <Stack.Item>
              <Limbs detail={detail} />
            </Stack.Item>
            <Stack.Divider />
          </>
        )}
        {detail.wounds && detail.wounds.length > 0 && (
          <Stack.Item>
            {detail.wounds.map((wound, index) => (
              <WoundLine key={`${wound.name}${index}`} wound={wound} />
            ))}
          </Stack.Item>
        )}
        <Stack.Item>
          <Vitals detail={detail} />
        </Stack.Item>
        {detail.threats.length > 0 && (
          <Stack.Item>
            <Box className="HordeMenu__subtitle">Grudges</Box>
            {detail.threats.map((threat) => (
              <Stack key={threat.name}>
                <Stack.Item grow>{threat.name}</Stack.Item>
                <Stack.Item color="label">{threat.threat}</Stack.Item>
              </Stack>
            ))}
          </Stack.Item>
        )}
        <Stack.Item className="HordeMenu__path">{detail.path}</Stack.Item>
      </Stack>
    </Section>
  );
};
