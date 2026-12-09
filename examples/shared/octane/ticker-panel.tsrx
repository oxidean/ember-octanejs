import { useService, useEmber } from 'ember-octanejs';

interface Metrics {
	visitors: number;
	revenue: number;
	alerts: string[];
	spike: () => void;
}

export function TickerPanel() @{
	const metrics = useService<Metrics>('metrics');
	const visitors = useEmber(() => metrics.visitors);
	const revenue = useEmber(() => metrics.revenue);
	const alertCount = useEmber(() => metrics.alerts.length);

	<div data-test-ticker-panel>
		<span data-test-ticker-visitors>{'visitors: ' + visitors}</span>
		<span data-test-ticker-revenue>{'revenue: $' + revenue}</span>
		<span data-test-ticker-alerts>{'alerts: ' + alertCount}</span>
		<button onClick={() => metrics.spike()}>Spike traffic</button>
	</div>
}
