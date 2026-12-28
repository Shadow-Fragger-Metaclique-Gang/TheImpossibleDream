import { useEffect, useState } from 'react';
import { useBackend } from 'tgui/backend';
import { DragSlider } from 'tgui/components';
import { Window } from 'tgui/layouts';
import { Box, Button, Stack, Tooltip } from 'tgui-core/components';
import {
  INK_FAINT,
  pageStyle,
  sectionHeaderStyle,
  tabBarStyle,
  tabStyle,
} from './common/parchment';

type Data = {
  master: number;
  effects: number;
  instruments: number;
  replace_uploaded_songs: boolean;
  music: number;
  adminmusic: number;
  streamedmusic: number;
  ambience: number;
  lobby: number;
  point_ambience_volume: number;
  point_ambience_independent: boolean;
  point_ambience: boolean;
  point_ambience_torch: boolean;
};

type VolumeRowProps = {
  label: string;
  value: number;
  id: string;
  hint?: string;
};

const VolumeRow = ({ label, value, id, hint }: VolumeRowProps) => {
  const { act } = useBackend<Data>();

  return (
    <DragSlider
      label={label}
      hint={hint}
      value={value}
      minValue={0}
      maxValue={100}
      unit="%"
      onChange={(volume) => act('set_volume', { id, value: volume })}
    />
  );
};

type ToggleRowProps = {
  label: string;
  enabled: boolean;
  id: string;
  hint?: string;
};

const ToggleRow = ({ label, enabled, id, hint }: ToggleRowProps) => {
  const { act } = useBackend<Data>();

  return (
    <Stack align="center" mb={0.75}>
      <Stack.Item basis="36%" shrink={0}>
        {hint ? (
          <Tooltip content={hint} position="right">
            <b>{label}</b>
          </Tooltip>
        ) : (
          <b>{label}</b>
        )}
      </Stack.Item>
      <Stack.Item grow>
        <Button
          width={5}
          textAlign="center"
          icon={enabled ? 'volume-up' : 'volume-mute'}
          selected={enabled}
          onClick={() => act('toggle', { id })}
        >
          {enabled ? 'On' : 'Off'}
        </Button>
      </Stack.Item>
    </Stack>
  );
};

const TABS = ['Gameplay Audio', 'Other Audio', 'Point Ambience'];

const frameStyle = {
  border: `1px solid ${INK_FAINT}`,
  borderRadius: '2px',
  background: 'var(--p-card-bg)',
  padding: '8px 10px',
};

export const VolumePowerMenu = () => {
  const { act, data, config } = useBackend<Data>();
  const [tab, setTab] = useState(0);
  const [content, setContent] = useState<HTMLDivElement | null>(null);
  const [height, setHeight] = useState(420);
  useEffect(() => {
    if (!content) return;
    let cancelled = false;
    const fitHeight = () => {
      if (cancelled) return;
      const scale = config.window.scale ? 1 : window.devicePixelRatio;
      const bounds = content.getBoundingClientRect();
      const zoom = content.offsetHeight
        ? bounds.height / content.offsetHeight
        : 1;
      const scroller = content.closest('.Layout__content');
      const scrolled = scroller?.scrollTop ?? 0;
      const scrollerPadding = scroller
        ? parseFloat(getComputedStyle(scroller).paddingBottom) || 0
        : 0;
      const wrapper = content.parentElement;
      const trailer = wrapper
        ? parseFloat(getComputedStyle(wrapper, '::after').height) || 0
        : 0;
      setHeight(
        Math.ceil(
          (bounds.bottom + (scrolled + scrollerPadding + trailer) * zoom) *
            scale,
        ),
      );
    };
    const frame = requestAnimationFrame(fitHeight);
    document.fonts.ready.then(fitHeight);
    return () => {
      cancelled = true;
      cancelAnimationFrame(frame);
    };
  }, [content, config.window.scale, config.window.theme, tab]);
  const {
    master,
    effects,
    instruments,
    replace_uploaded_songs,
    music,
    adminmusic,
    streamedmusic,
    ambience,
    lobby,
    point_ambience_volume,
    point_ambience_independent,
    point_ambience,
    point_ambience_torch,
  } = data;

  return (
    <Window width={440} height={height} theme="parchment">
      <Window.Content scrollable>
        <div
          ref={setContent}
          className="AudioSettings"
          style={{
            ...pageStyle,
            minHeight: 'auto',
            padding: '10px 16px 12px 16px',
          }}
        >
          <div style={{ ...sectionHeaderStyle, marginTop: 0 }}>
            Master Volume
          </div>
          <VolumeRow label="Master" value={master ?? 100} id="master" />
          <div style={tabBarStyle}>
            {TABS.map((label, index) => (
              <div
                key={label}
                style={tabStyle(tab === index)}
                onClick={() => setTab(index)}
              >
                {label}
              </div>
            ))}
          </div>
          <div style={frameStyle}>
            {tab === 0 && (
              <>
                <VolumeRow
                  label="Sound Effects"
                  value={effects ?? 50}
                  id="effects"
                  hint="Combat, steps, items, doors."
                />
                <VolumeRow
                  label="Area Ambience"
                  value={ambience ?? 50}
                  id="ambience"
                  hint="Area loops and rain."
                />
                <VolumeRow
                  label="Instruments"
                  value={instruments ?? 50}
                  id="instruments"
                  hint="Bards and music boxes."
                />
                <Box ml={1} mt={-0.5} mb={0.5}>
                  <Button.Checkbox
                    checked={replace_uploaded_songs ?? false}
                    compact
                    fontSize="0.85em"
                    tooltip="Replaces player uploads."
                    tooltipPosition="right"
                    onClick={() =>
                      act('toggle', { id: 'replace_uploaded_songs' })
                    }
                  >
                    Use In-Game Songs Instead
                  </Button.Checkbox>
                </Box>
                <VolumeRow
                  label="World Music"
                  value={music ?? 50}
                  id="music"
                  hint="Area and combat music."
                />
              </>
            )}
            {tab === 1 && (
              <>
                <VolumeRow
                  label="Streamed Music"
                  value={streamedmusic ?? 50}
                  id="streamedmusic"
                  hint="Chat panel music."
                />
                <VolumeRow
                  label="Admin-Played Sounds"
                  value={adminmusic ?? 50}
                  id="adminmusic"
                />
                <VolumeRow
                  label="Lobby Music"
                  value={lobby ?? 50}
                  id="lobby"
                  hint="Title screen."
                />
              </>
            )}
            {tab === 2 && (
              <>
                <VolumeRow
                  label="Volume"
                  value={point_ambience_volume ?? 100}
                  id="point_ambience_volume"
                />
                <ToggleRow
                  label="Independent Volume"
                  enabled={point_ambience_independent ?? true}
                  id="point_ambience_independent"
                  hint="Ignores Master."
                />
                <ToggleRow
                  label="Point Ambience"
                  enabled={point_ambience ?? true}
                  id="point_ambience"
                />
                <ToggleRow
                  label="Torchlight"
                  enabled={point_ambience_torch ?? true}
                  id="point_ambience_torch"
                  hint="Sconces, firebowls, held torches."
                />
              </>
            )}
          </div>
        </div>
      </Window.Content>
    </Window>
  );
};
