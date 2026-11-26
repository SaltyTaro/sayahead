// One Firebase AI Logic model instance per inference mode, as Firebase recommends.
//   board   ONLY_IN_CLOUD     the clinic PDF -> a visit board (on-device models can't read PDFs)
//   compose PREFER_ON_DEVICE  tiles -> drafts, offline and private in the room
//   recap   ONLY_ON_DEVICE    the visit log -> a recap; the log never leaves the device
import {
  getGenerativeModel,
  InferenceMode,
  type GenerativeModel,
  type LanguageModelCreateOptions,
} from 'firebase/ai';
import { getAi } from '../firebase';
import { resources } from '../resources';

export const CLOUD_MODEL = 'gemini-3.5-flash-lite';
/** The board call reads a whole PDF; it can use a stronger cloud model than composing does. */
export const BOARD_MODEL = (import.meta.env.VITE_BOARD_MODEL as string | undefined) || CLOUD_MODEL;

export type Route = 'prefer-on-device' | 'only-on-device' | 'only-in-cloud';

/**
 * English text in, English text out. The SDK's default also declares image input, which makes
 * Chrome report the model unavailable where multimodal Nano isn't installed.
 */
export const TEXT_ONLY: LanguageModelCreateOptions = {
  expectedInputs: [{ type: 'text', languages: ['en'] }],
  expectedOutputs: [{ type: 'text', languages: ['en'] }],
};

const MODE = {
  'prefer-on-device': InferenceMode.PREFER_ON_DEVICE,
  'only-on-device': InferenceMode.ONLY_ON_DEVICE,
  'only-in-cloud': InferenceMode.ONLY_IN_CLOUD,
} as const;

const composeModels = new Map<Route, GenerativeModel>();

/**
 * Compose models carry no systemInstruction: Chrome's on-device path ignores it, so the
 * instructions travel inside the prompt for both backends (see composer.ts).
 */
export function composeModel(route: Route): GenerativeModel {
  let model = composeModels.get(route);
  if (!model) {
    model = getGenerativeModel(getAi(), {
      mode: MODE[route],
      onDeviceParams: { createOptions: { ...TEXT_ONLY } },
      inCloudParams: { model: CLOUD_MODEL, generationConfig: { temperature: 0.5, maxOutputTokens: 400 } },
    });
    composeModels.set(route, model);
  }
  return model;
}

let boardModelInstance: GenerativeModel | undefined;

export function boardModel(): GenerativeModel {
  boardModelInstance ??= getGenerativeModel(getAi(), {
    mode: InferenceMode.ONLY_IN_CLOUD,
    inCloudParams: {
      model: BOARD_MODEL,
      systemInstruction: resources.boardInstructions,
      generationConfig: {
        temperature: 0.2,
        responseMimeType: 'application/json',
        responseJsonSchema: resources.boardSchema,
      },
    },
  });
  return boardModelInstance;
}

export const RECAP_SCHEMA = {
  type: 'object',
  properties: {
    asked: { type: 'array', items: { type: 'string' } },
    declined: { type: 'array', items: { type: 'string' } },
    followUps: { type: 'array', items: { type: 'string' } },
  },
  required: ['asked', 'declined', 'followUps'],
  additionalProperties: false,
};

let recapModelInstance: GenerativeModel | undefined;

export function recapModel(): GenerativeModel {
  recapModelInstance ??= getGenerativeModel(getAi(), {
    mode: InferenceMode.ONLY_ON_DEVICE,
    onDeviceParams: {
      createOptions: { ...TEXT_ONLY },
      promptOptions: { responseConstraint: RECAP_SCHEMA },
    },
  });
  return recapModelInstance;
}
