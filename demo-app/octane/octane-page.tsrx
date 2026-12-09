import { useState } from 'octane';

export function OctanePage(props: { model?: { title?: string } }) @{
	const [count, setCount] = useState(0);

	<main data-test-octane-page>
		<h1>{props.model?.title ?? 'Octane-rendered route'}</h1>
		<p>{'Whole route rendered by Octane. Count: ' + count}</p>
		<button onClick={() => setCount((c) => c + 1)}>+1</button>
	</main>
}
