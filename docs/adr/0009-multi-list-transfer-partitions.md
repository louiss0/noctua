# Multi-list transfer partitions

Status: accepted

## Context

The original `TransferField` model had exactly two privileged sides, Available and Selected, and emitted only the selected values as `List<T>?`. That model cannot express distribution across several named lists. It also makes drag-and-drop less useful because there is only one possible destination.

The generalized interaction needs to support many lists in a terminal. Visible columns are necessary for direct mouse drops, but not every configured list can always fit. Keyboard users therefore need a complete target picker independent of which list columns are visible. The terminal can provide cell-based drag feedback, but it cannot provide pixel-perfect GUI dragging or pointer capture outside the field.

## Decision

`TransferField` is generalized into a named-list partition editor rather than preserved as a two-side-only control.

- Configuration is `Map<String, List<TransferOption<T>>>`. Map keys name the transfer lists and insertion order defines list order. Every list, including empty lists, is part of the partition.
- Every configured option belongs to exactly one list at a time. Duplicate option values across lists are invalid.
- The answer is `Map<String, List<T>>?`. It remains null until meaningful interaction. Once answered, every configured list key is present and each value list uses flattened configured order — map insertion order first, then each list's configured option order — never transfer or arrival order.
- `initialValues` and `TransferOption.initiallySelected` are removed because initial membership is already expressed by the configured partition and there is no privileged selected list.
- `maxSelections` becomes a uniform per-list capacity rather than a total selection count.
- Ctrl+U clears the answer to null and restores the initially configured partition rather than privileging one list as a default source.
- Batch marks are global across all lists. `a` adds the active list's transferable rows to the batch and `c` clears the whole batch. Pressing Enter after marking opens a destination picker with a frozen payload; arrow keys choose a destination, Enter commits the batch there, and Escape cancels the targeting interaction without moving the batch.
- Left and Right move through every configured list in order and page the visible columns so the active list becomes visible. Up and Down move within the active list.
- Dragging a marked row carries the global batch. Dragging an unmarked row carries only that row. Direct mouse drops work on visible destination columns.
- A compact cell-based drag ghost follows the mouse inside the editor. It represents either the dragged row or the count of the dragged batch.
- Inline and modal editing remain supported. Modal editing continues to use draft semantics under the form-owned editing-surface seam.

## Considered options

- **Separate multi-list field**: rejected because the chosen product direction is for `TransferField` itself to become the generalized partition editor, accepting the breaking interface change.
- **Generalized answer but unchanged two-side configuration**: rejected because a privileged selected side conflicts with arbitrary named-list membership.
- **Map only for answers, flat configuration for options**: rejected in favor of the simpler map-of-options configuration chosen for the public interface.
- **List-local batches**: rejected because users need to assemble one batch across several source lists before choosing a destination.
- **All lists always visible**: rejected because terminal width is finite and many lists cannot remain legible in one grid.
- **One list visible at a time**: rejected because direct dragging requires visible destination columns.
- **Pixel-style drag animation**: rejected because terminal rendering is cell-based and Nocterm does not provide pointer capture outside the field.

## Consequences

- This is a breaking interface change: construction, answer type, seeding, and capacity semantics all change.
- Empty lists are semantically significant and must be preserved in answered partition maps.
- Marks already in the chosen destination are no-ops for capacity purposes; only incoming membership can increase destination size.
- The editing model must distinguish target-picker cancellation from whole-answer reset. Escape cancels targeting or a modal draft; Ctrl+U clears the answer and restores configured membership.
- Mouse-only users can drop only onto visible columns, while keyboard users can target every configured list through the picker.
- The drag ghost is useful feedback but is not a promise of continuous tracking outside the editor surface.
- Tests must cover map-shape answers, partition invariants, hidden-list paging, target-picker cancellation, per-list capacity, global batches, batch drag payloads, and modal draft isolation.
