# File shelf specification

## Purpose

Define how a shelf collects file references and determines which originals are offered in a copy-only drag.

## Requirements

### Requirement: Ordered file references

A shelf SHALL collect local file references in input order without loading their contents into the model. The file-only model SHALL ignore non-file input.

#### Scenario: Add files from different folders

- **WHEN** a user adds one file and then two more from a different folder
- **THEN** the shelf contains three references in arrival order
- **AND** the user can inspect their names and the total count

#### Scenario: Unsupported content

- **WHEN** a web URL is offered to the file-only shelf
- **THEN** the shelf adds no file reference for that URL

### Requirement: File identity within a shelf

The shelf SHALL compare standardized file paths within that shelf and keep only the first occurrence of each path.

#### Scenario: Repeat an existing path

- **WHEN** the user adds A, B and another reference to A
- **THEN** the shelf contains A followed by B exactly once each

#### Scenario: Identical display names

- **WHEN** the user adds `north/sample.txt` and `south/sample.txt`
- **THEN** both files remain available and their original references are distinct

### Requirement: Ordered drag scope

A drag SHALL freeze the intended file references in shelf order when the operation begins. Stack and group drags SHALL use the selection when present and the entire shelf otherwise.

#### Scenario: Selection order differs from shelf order

- **WHEN** a shelf contains A, B, C and the user selects C then A and drags the stack
- **THEN** the payload contains A followed by C
- **AND** adding D or selecting B during the drag does not change it

#### Scenario: Empty selection

- **WHEN** a populated shelf has no selection and the user drags its group handle
- **THEN** all files are offered together in one operation

### Requirement: Original file ownership

The shelf MUST offer copy-only drags and MUST preserve the user's originals on every outcome. Removing references, closing or quitting MUST NOT delete, rename or move the referenced files.

#### Scenario: Complete or abandon a drag

- **WHEN** a destination accepts, rejects or cancels an outgoing drag
- **THEN** all references remain on the shelf
- **AND** the originals keep their paths and contents

#### Scenario: Drop back onto the source shelf

- **WHEN** a drag returns to the shelf that started it
- **THEN** that shelf rejects the drop without changing its collection

#### Scenario: Remove a file and quit

- **WHEN** the user removes a file reference, closes the shelf and quits
- **THEN** the original file and all other originals remain untouched
