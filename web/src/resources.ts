// The shared contract (../shared), bundled at build time. The iOS app bundles the same files.
import tilesJson from '@shared/core-tiles.json';
import guardConfigJson from '@shared/guard-config.json';
import sampleBoardJson from '@shared/sample/sample-board.json';
import boardSchemaJson from '@shared/board.schema.json';
import probeJson from '@shared/eval/guardrail-probe.json';
import composeInstructions from '@shared/prompts/compose.instructions.txt?raw';
import composePrompt from '@shared/prompts/compose.prompt.txt?raw';
import composeRepair from '@shared/prompts/compose.repair.txt?raw';
import boardInstructions from '@shared/prompts/board.instructions.txt?raw';
import recapInstructions from '@shared/prompts/recap.instructions.txt?raw';
import { allTiles, type ChosenItem, type CoreTile, type CoreTileSet, type GuardConfig, type VisitBoard } from './core/models';
import { MeaningGuard } from './core/guard';

export interface ProbeCase {
  id: string;
  tiles: string[];
  typed: string;
}

const tiles = tilesJson as unknown as CoreTileSet;
const guardConfig = guardConfigJson as GuardConfig;
const sampleBoard = sampleBoardJson as VisitBoard;

/** board.schema.json without the keys Gemini's responseJsonSchema doesn't need. */
function schemaForGemini(): Record<string, unknown> {
  const { $schema: _s, $id: _i, ...rest } = boardSchemaJson as Record<string, unknown>;
  return rest;
}

export const resources = {
  tiles,
  guardConfig,
  sampleBoard,
  boardSchema: schemaForGemini(),
  probe: probeJson as { visitTitle: string; cases: ProbeCase[] },
  composeInstructions,
  composePrompt,
  composeRepair,
  boardInstructions,
  recapInstructions,
  meaningGuard: new MeaningGuard(guardConfig, tiles),
};

export function coreTile(id: string): CoreTile | undefined {
  return allTiles(tiles).find((t) => t.id === id);
}

/** Resolves a probe tile string: a core tile id, else a board question, else a board term. */
export function chosenItemFor(raw: string, board: VisitBoard = sampleBoard): ChosenItem {
  const tile = coreTile(raw);
  if (tile) return { type: 'core', tile };
  if (board.topics.some((t) => t.questions.includes(raw))) return { type: 'question', text: raw };
  return { type: 'term', text: raw };
}
