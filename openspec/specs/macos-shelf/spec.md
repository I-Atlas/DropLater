# macOS shelf specification

## Purpose

Describe the macOS controls for collecting files, choosing a transfer scope and organizing independent shelf windows during a session.

## Requirements

### Requirement: One file chooser across windows

Clicking **Drop for later** on an empty shelf or choosing **Add Files…** from the ellipsis menu SHALL open one file chooser for the originating shelf. Further requests MUST bring that chooser forward without changing its destination.

#### Scenario: Repeated requests

- **WHEN** the user repeatedly clicks the empty target on shelf A and requests files from shelf B while the chooser is open
- **THEN** a single chooser names shelf A
- **AND** confirming a selection adds those files only to A

#### Scenario: Cancel and try again

- **WHEN** the user cancels the chooser once and requests files from B
- **THEN** neither collection has changed and the new chooser targets B

### Requirement: Compact and expanded views

The shelf SHALL start compact, display stacked previews and a count or filename when populated, and expand into a selectable grid with filenames and parent folders. Both populated views SHALL expose Share at bottom right and Close at top left.

#### Scenario: Inspect and collapse

- **WHEN** the user clicks the stack, its caption or the down chevron
- **THEN** the grid opens and can scroll through additional rows
- **AND** the up chevron returns to the stack with the selection intact

### Requirement: Coordinated transitions

The panel and previews SHALL expand and collapse together, honoring both the user animation setting and macOS Reduce Motion.

#### Scenario: Reverse while resizing

- **WHEN** the user reverses an in-progress transition
- **THEN** the panel and previews continue from the current frame and progress
- **AND** collapsing at a display edge returns the stack to its original position if the user has not moved it

#### Scenario: Motion disabled

- **WHEN** the user switches views with Reduce Motion enabled or shelf animation disabled
- **THEN** the final layout appears immediately

### Requirement: Selection and removal

The grid SHALL support click, Command-click, Shift-click, Command-Shift-click and Command-A. A blank click in either view SHALL clear selection. Delete and minus SHALL remove only the selected references.

#### Scenario: Change selection

- **WHEN** the user clicks a tile and Command-clicks a second one
- **THEN** the first click replaces the prior selection and the second toggles just that tile
- **AND** Command-A selects the whole shelf

#### Scenario: Select a range

- **WHEN** the user Shift-clicks another tile after setting an anchor
- **THEN** the inclusive range in shelf order replaces the selection
- **AND** holding Command with Shift adds that range to the prior selection instead

#### Scenario: Clear a selection or remove the last file

- **WHEN** the user clicks unused space in the grid or beside the stack
- **THEN** the selection clears without removing any references
- **AND** subsequently selecting every file and using Delete or minus returns to the compact empty target

#### Scenario: Escape outside an active transfer

- **WHEN** the user presses Escape repeatedly in a populated grid with a selection
- **THEN** the shelf first clears the selection, then collapses, then hides

### Requirement: Tile drag scope

Dragging a selected tile SHALL export the ordered selection. Dragging an unselected tile SHALL export just that file without changing the existing selection.

#### Scenario: Drag outside the selected set

- **WHEN** A and C are selected and the user drags B
- **THEN** the payload contains only B and A and C stay selected

#### Scenario: Drag a selected tile

- **WHEN** A and C are selected in shelf order A, B, C and the user drags C
- **THEN** A and C are offered together in that order

### Requirement: Independent session windows

Each shelf SHALL own its files, selection, name, pin, color and window. The menu SHALL group pinned and recent shelves. Quit SHALL forget all session references, including pins.

#### Scenario: Create and distinguish shelves

- **WHEN** the user chooses New Shelf or presses Command-N with a shelf focused
- **THEN** a separate empty panel receives focus
- **AND** renaming, pinning or adding a reference from another shelf does not change the source shelf

#### Scenario: Close and reopen

- **WHEN** the user closes a populated or pinned shelf with × or Command-W
- **THEN** it remains available from the menu with its state intact until quit
- **AND** closing an empty unpinned shelf discards it

### Requirement: Edge docking

The top grip SHALL move a window independently of file drags. With docking enabled, releasing within 12 points of a left or right work-area edge SHALL dock the shelf as a separate tab when space permits.

#### Scenario: Dock multiple shelves

- **WHEN** two shelves are dragged to the same edge or docked through the menu
- **THEN** their tabs occupy separate positions inside the work area
- **AND** a full edge leaves the additional shelf undocked with a notice

#### Scenario: Restore a tab

- **WHEN** the user clicks the tab, chooses the shelf from the menu or turns off docking
- **THEN** the shelf returns with its files, selection and view preserved

### Requirement: Shelf menu and colors

The full 28 × 28 point ellipsis button SHALL respond to hover and clicks. Its palette SHALL apply neutral, blue, purple, pink, orange, green or teal to the current shelf across its empty, compact, expanded and docked views.

#### Scenario: Use the button rim

- **WHEN** the pointer enters the button outside the dots
- **THEN** the button highlights and a click there opens the menu
- **AND** the highlight clears on pointer exit

#### Scenario: Customize one shelf

- **WHEN** the user chooses a swatch
- **THEN** that shelf's background and accents update without changing files, selection or other shelves
- **AND** the gray swatch restores the neutral background and system accent

### Requirement: Application preferences

Settings SHALL persist new shelf color, launch visibility, docking, animation, shake sensitivity and the Control–Option shortcut choice of S, D or L separately from session contents.

#### Scenario: New shelf default

- **WHEN** the default changes to orange while a teal shelf is open
- **THEN** the existing shelf stays teal and new shelves start orange, including after relaunch
- **AND** an absent or unrecognized color preference falls back to neutral

#### Scenario: Disable gesture monitoring

- **WHEN** the user chooses Off instead of Low, Normal or High shake sensitivity
- **THEN** drag monitoring stops and the menu and registered shortcut remain available
