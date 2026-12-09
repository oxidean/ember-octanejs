import { useService, useEmber } from 'ember-octanejs';

interface Metrics {
	visitors: number;
	revenue: number;
	alerts: string[];
}

// Rendered as a whole Ember route via octaneComponent() — @model and
// @controller arrive as Octane props.
export function ReportView(props: { model?: { period: string; rows: number[] } }) @{
	const metrics = useService<Metrics>('metrics');
	const visitors = useEmber(() => metrics.visitors);

	<div data-test-report>
		<h2>{'Report: ' + (props.model?.period ?? 'live')}</h2>
		<p data-test-report-visitors>{'current visitors: ' + visitors}</p>
		<ul>
			{(props.model?.rows ?? []).map((n: number, i: number) => (
				<li key={i} data-test-report-row>{'day ' + (i + 1) + ': ' + n}</li>
			))}
		</ul>
	</div>
}
