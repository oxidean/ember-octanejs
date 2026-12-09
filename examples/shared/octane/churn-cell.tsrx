import { useLayoutEffect } from 'octane';

// ChurnCellA/ChurnCellB are two distinct component types — slot.variant swaps
// exercise Octane's different-type remount path (not just a prop update).
// Mount/unmount counting lives in layout effects so it counts real mounts,
// not renders.

export function ChurnCellA(props: { tick: number; slot: number }) @{
	useLayoutEffect(() => {
		(globalThis as any).__edgeMounts = ((globalThis as any).__edgeMounts ?? 0) + 1;
		return () => {
			(globalThis as any).__edgeCleanups = ((globalThis as any).__edgeCleanups ?? 0) + 1;
		};
	}, []);

	<div data-test-churn-cell data-variant="a">
		<span>{'slot ' + props.slot + ' · A · ' + props.tick}</span>
	</div>
}

export function ChurnCellB(props: { tick: number; slot: number }) @{
	useLayoutEffect(() => {
		(globalThis as any).__edgeMounts = ((globalThis as any).__edgeMounts ?? 0) + 1;
		return () => {
			(globalThis as any).__edgeCleanups = ((globalThis as any).__edgeCleanups ?? 0) + 1;
		};
	}, []);

	<div data-test-churn-cell data-variant="b">
		<span>{'slot ' + props.slot + ' · B · ' + props.tick}</span>
	</div>
}
