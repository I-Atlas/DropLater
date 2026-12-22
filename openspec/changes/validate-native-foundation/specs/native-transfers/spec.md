# Native transfers

## Purpose

Establish that a file drag survives shelf activation and that a real desktop destination receives exactly the requested files.

## ADDED Requirements

### Requirement: Reveal without stealing the drag

A menu bar or tray command and a configurable shortcut SHALL show a floating shelf near the pointer within the active display's work area. Revealing during an external drag MUST preserve that drag and the source application's focus.

#### Scenario: Reveal from the source application

- **WHEN** the user starts a file drag in Finder or Explorer and invokes the shortcut without releasing the pointer
- **THEN** the shelf appears on the pointer's display inside the work area
- **AND** the same ongoing drag can land without reactivating the source

#### Scenario: Deliberate keyboard interaction

- **WHEN** the user deliberately clicks a visible shelf
- **THEN** the shelf can receive keyboard commands

### Requirement: Shake during an external drag

Shake detection SHALL use the minimum pointer signal needed to recognize alternating movement. It SHALL reveal the shelf at most once per drag and retain a usable shortcut when monitoring is unavailable.

#### Scenario: Deliberate shake

- **WHEN** the user shakes horizontally during an ongoing external file drag and continues moving
- **THEN** the shelf appears once and accepts that drag without a restart

#### Scenario: Monitoring unavailable

- **WHEN** monitoring is disabled or access is denied and the user invokes the shortcut
- **THEN** the shelf remains reachable without granting additional gesture access

### Requirement: Real desktop file input

The shelf SHALL accept successive native file drops from different directories as ordered local references and display the count and names.

#### Scenario: Collect from two folders

- **WHEN** the user drops `notes.txt` and then `north/sample.txt` from the system file manager
- **THEN** the compact shelf indicates two files and inspection shows both names
- **AND** the files remain in their original directories

### Requirement: Single native copy operation

A group drag SHALL advertise copy only and keep its providers alive until the session ends. The same payload MUST work with file manager folders and draft attachment areas.

#### Scenario: Copy two files to a folder

- **WHEN** the user drags the two-file stack into an empty Finder or Explorer folder
- **THEN** one operation creates both copies with the original names and bytes
- **AND** both shelf references and originals remain intact

#### Scenario: Abort before dropping

- **WHEN** the user presses Escape while dragging into another empty folder
- **THEN** no copy appears and both files remain available for retry

#### Scenario: Attach by dragging

- **WHEN** the user drops the stack into a blank unsent draft
- **THEN** the draft contains exactly those two attachments and the shelf retains both references

### Requirement: System share picker

The active shelf SHALL invoke the operating system's share UI with native file representations for exactly the requested references. A receiving draft MUST contain the intended files.

#### Scenario: Compare selection with whole shelf

- **WHEN** the user opens Share with one of two files selected and then repeats with no selection
- **THEN** the real system picker appears both times
- **AND** separate unsent drafts contain exactly the selected file and both files respectively

#### Scenario: Cancel or handle unavailable sharing

- **WHEN** the picker is dismissed or unavailable
- **THEN** the current selection and all references remain intact
- **AND** verification of an unavailable target remains pending
