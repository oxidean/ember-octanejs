import { useState, useLayoutEffect } from 'octane';
import { useService, useEmber, useRouter } from 'ember-octanejs';

export function Counter(props: { label?: string }) @{
	const [count, setCount] = useState(0);

	<div data-test-octane-counter>
		<span>{(props.label ?? 'Octane count: ') + count}</span>
		<button onClick={() => setCount((c) => c + 1)}>+1</button>
	</div>
}

export function Mirror(props: { value: number }) @{
	<p data-test-octane-mirror>{'Mirror: ' + props.value}</p>
}

interface DemoCounter {
	clicks: number;
	increment: () => void;
}

export function SessionPanel() @{
	const counter = useService<DemoCounter>('demo-counter');
	const clicks = useEmber(() => counter.clicks);

	<div data-test-session-panel>
		<p>{'Octane sees service clicks: ' + clicks}</p>
		<button onClick={() => counter.increment()}>Increment (from Octane)</button>
	</div>
}

/**
 * useService-only consumer (no useEmber): re-renders on every Ember flush
 * via the coarse epoch bump — pins that path independently.
 */
export function CoarsePanel() @{
	const counter = useService<DemoCounter>('demo-counter');

	<p data-test-coarse-panel>{'Coarse clicks: ' + counter.clicks}</p>
}

/**
 * A useEmber getter that throws once when window.__throwNextGetter is set —
 * verifies a throwing subscriber doesn't starve sibling subscribers.
 */
export function ThrowingMirror() @{
	const counter = useService<DemoCounter>('demo-counter');
	const clicks = useEmber(() => {
		if ((window as any).__throwNextGetter) {
			(window as any).__throwNextGetter = false;
			throw new Error('getter boom');
		}
		return counter.clicks;
	});

	<p data-test-throwing-mirror>{'Throwing clicks: ' + clicks}</p>
}

/**
 * Proves Octane cleanup actually runs on unmount (the DOM disappearing
 * alone would pass even if root.unmount() never fired).
 */
export function EffectProbe() @{
	// layout effect — fires synchronously inside the flushSync render, so the
	// test doesn't depend on passive-effect scheduling.
	useLayoutEffect(() => {
		(window as any).__octaneMounts = ((window as any).__octaneMounts ?? 0) + 1;
		return () => {
			(window as any).__octaneCleanups = ((window as any).__octaneCleanups ?? 0) + 1;
		};
	}, []);

	<div data-test-effect-probe>probe mounted</div>
}

/**
 * Throws during render when `when` is truthy — for error-path tests
 * (waiter balance, Ember survives a broken island).
 */
export function Boom(props: { when?: boolean }) @{
	if (props.when) throw new Error('octane fixture boom');

	<div data-test-boom>still alive</div>
}

/**
 * Calls an Ember-side callback prop — the Octane → Ember direction.
 */
export function CallbackPanel(props: { onSave?: (n: number) => void }) @{
	const [n, setN] = useState(0);

	<button
		data-test-callback-panel
		onClick={() => {
			const v = n + 1;
			setN(v);
			props.onSave?.(v);
		}}
	>
		save
	</button>
}

/**
 * useRouter() bridge — navigates via the Ember router service.
 */
export function RouterButton() @{
	const router = useRouter();

	<button
		data-test-router-button
		onClick={() => router.transitionTo('octane-page')}
	>
		go to octane-page
	</button>
}

export function OctanePage(props: { model?: { title?: string } }) @{
	const [count, setCount] = useState(0);

	<main data-test-octane-page>
		<h1>{props.model?.title ?? 'Octane-rendered route'}</h1>
		<p>{'Whole route rendered by Octane. Count: ' + count}</p>
		<button onClick={() => setCount((c) => c + 1)}>+1</button>
	</main>
}
