export function ChurnCell(props: { variant: 'a' | 'b'; tick: number; slot: number }) @{
	(globalThis as any).__edgeMounts = ((globalThis as any).__edgeMounts ?? 0) + 1;

	<div data-test-churn-cell data-variant={props.variant}>
		<span>{'slot ' + props.slot + ' · variant ' + props.variant + ' · ' + props.tick}</span>
	</div>
}
