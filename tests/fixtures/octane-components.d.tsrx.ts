import type { ComponentBody } from 'octane';
export declare const Counter: ComponentBody<{ label?: string }>;
export declare const Mirror: ComponentBody<{ value: number }>;
export declare const SessionPanel: ComponentBody<object>;
export declare const CoarsePanel: ComponentBody<object>;
export declare const ThrowingMirror: ComponentBody<object>;
export declare const EffectProbe: ComponentBody<object>;
export declare const Boom: ComponentBody<{ when?: boolean }>;
export declare const CallbackPanel: ComponentBody<{
  onSave?: (n: number) => void;
}>;
export declare const RouterButton: ComponentBody<object>;
export declare const OctanePage: ComponentBody<{
  model?: { title?: string };
}>;
