import { useService, useEmber } from 'ember-octanejs';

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
