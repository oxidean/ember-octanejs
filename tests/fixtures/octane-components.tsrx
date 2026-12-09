import { useState } from 'octane';
import { useService, useEmber } from 'ember-octanejs';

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

export function OctanePage(props: { model?: { title?: string } }) @{
	const [count, setCount] = useState(0);

	<main data-test-octane-page>
		<h1>{props.model?.title ?? 'Octane-rendered route'}</h1>
		<p>{'Whole route rendered by Octane. Count: ' + count}</p>
		<button onClick={() => setCount((c) => c + 1)}>+1</button>
	</main>
}
