# File sharing specification

## Purpose

Define the scope, validation and lifetime of a file-only share independently of the operating system picker.

## Requirements

### Requirement: Share scope and count

Share SHALL use the selected references of the active shelf, falling back to all its files. The control SHALL expose the intended count and be unavailable when the shelf is empty.

#### Scenario: Share a subset

- **WHEN** the user selects two of three files and invokes Share
- **THEN** the control identifies two items and only those two are prepared in shelf order

#### Scenario: Share all files on one shelf

- **WHEN** the user clears the selection on a three-file shelf while another shelf is open
- **THEN** Share identifies three items and prepares exactly the active shelf's files

#### Scenario: No files

- **WHEN** the active shelf contains no files
- **THEN** the user cannot open a share picker for that shelf

### Requirement: Frozen share payload

The application SHALL capture an ordered value snapshot when sharing starts. Changes to live shelf contents or selection MUST NOT modify that operation.

#### Scenario: Incoming files and reselection during sharing

- **WHEN** the user starts sharing A and C from A, B, C and then adds D and selects B
- **THEN** the share adapter receives only A and C in that order
- **AND** cancellation leaves A, B, C, D on the shelf with B selected

### Requirement: Complete file handoff

The file-only implementation SHALL validate every requested file before handing content to the OS. An inaccessible file MUST block the entire handoff and identify the affected file. A failure to prepare any provider MUST block the handoff without silent omission or substitution.

#### Scenario: File disappears

- **WHEN** the payload includes a readable file and the missing `missing.txt`
- **THEN** the user sees which file is unavailable and no payload is handed off
- **AND** both references remain available for correction

#### Scenario: Incomplete provider set

- **WHEN** a native representation cannot be created for one requested file
- **THEN** no partial share or local path string is sent to the picker
- **AND** the user sees a preparation error

### Requirement: Non-destructive picker outcomes

Opening the system picker MUST NOT count as confirmed delivery. The application SHALL retain the collection and current selection after dismissal, failure, cancellation, handoff or an unknown outcome.

#### Scenario: Dismiss or fail after showing the picker

- **WHEN** the user closes the picker or the selected service reports a failure
- **THEN** no item is removed and the current selection is unchanged

#### Scenario: Open a draft

- **WHEN** a target opens a draft for the selected files
- **THEN** the shelf remains intact and the application does not claim delivery
