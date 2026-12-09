export function BenchCell(props: { tick: number; id: number }) @{
	// Module-global render counter — the benchmark measures how many Octane
	// renders actually ran per Ember-driven prop push.
	(globalThis as any).__benchRenders = ((globalThis as any).__benchRenders ?? 0) + 1;

	<div data-test-bench-cell>
		<span class="cell-id">{'#' + props.id}</span>
		<span class="cell-tick" data-test-bench-tick>{'tick ' + props.tick}</span>
	</div>
}
