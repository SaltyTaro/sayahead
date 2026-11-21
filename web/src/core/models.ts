// Types for the shared contract in ../shared. The Swift twin is ios/Core/Sources/SayAheadCore/Models.swift.

export type TileKind = 'immediate' | 'response' | 'feeling' | 'question';

export interface CoreTile {
  id: string;
  label: string;
  say: string;
  kind: TileKind;
  polarity?: 'positive' | 'negative';
  mustInclude: string[][];
  flagIfUnchosen?: string[];
}

export interface CoreTileSet {
  version: number;
  immediate: CoreTile[];
  responses: CoreTile[];
  feelings: CoreTile[];
  questions: CoreTile[];
}

export function allTiles(set: CoreTileSet): CoreTile[] {
  return [...set.immediate, ...set.responses, ...set.feelings, ...set.questions];
}

export interface Topic {
  id: string;
  label: string;
  gloss: string;
  pages: number[];
  words: string[];
  questions: string[];
}

export interface VisitBoard {
  title: string;
  topics: Topic[];
  youMayHear: { phrase: string; topicId: string }[];
}

/** One item in the message bar, in tap order. */
export type ChosenItem =
  | { type: 'core'; tile: CoreTile }
  | { type: 'term'; text: string }
  | { type: 'question'; text: string };

export function displayOf(item: ChosenItem): string {
  return item.type === 'core' ? item.tile.label : item.text;
}

export interface GuardConfig {
  version: number;
  maxWords: number;
  maxSentences: number;
  phraseCoverage: number;
  negations: string[];
  stopwords: string[];
  questionWords: string[];
}
