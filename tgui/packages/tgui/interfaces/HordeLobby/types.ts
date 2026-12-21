import type { BooleanLike } from 'tgui-core/react';

export type Option = {
  id: string;
  name: string;
};

export type ThemeOption = Option & {
  first: BooleanLike;
};

export type MutatorOption = Option & {
  first: BooleanLike;
  needs: string[];
};

export type Tally = {
  votes: number;
  bars: number;
  barred: BooleanLike;
  bar_mine: BooleanLike;
  bar_forced: BooleanLike;
};

export type Ballot = {
  theme: string | null;
  mutator: string | null;
  nights: number | null;
  provisions: string | null;
};

export type Outcome = {
  theme: string | null;
  mutator: string | null;
  nights: number;
  provisions: string;
  barred_themes: string[];
  barred_mutators: string[];
};

export type HordeLobbyData = {
  themes: ThemeOption[];
  mutators: MutatorOption[];
  no_mutator: string;
  max_nights: number;
  levels: string[];
  closed: BooleanLike;
  can_vote: BooleanLike;
  starts_in: number;
  waiting: BooleanLike;
  can_force: BooleanLike;
  forced: Ballot;
  ballots: number;
  theme_votes: Record<string, Tally>;
  mutator_votes: Record<string, Tally>;
  no_mutator_votes: number;
  night_votes: number[];
  provision_votes: Record<string, number>;
  mine: Ballot;
  outcome?: Outcome;
};
