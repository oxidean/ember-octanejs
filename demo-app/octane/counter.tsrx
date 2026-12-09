import { useState } from 'octane';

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
