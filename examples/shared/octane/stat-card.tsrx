export function StatCard(props: {
	label: string;
	value: string | number;
	trend?: 'up' | 'down' | 'flat';
}) @{
	const arrow =
		props.trend === 'up' ? '▲' : props.trend === 'down' ? '▼' : '●';

	<div data-test-stat-card data-trend={props.trend ?? 'flat'}>
		<span class="stat-label">{props.label}</span>
		<span class="stat-value" data-test-stat-value>{String(props.value)}</span>
		<span class="stat-trend">{arrow}</span>
	</div>
}
