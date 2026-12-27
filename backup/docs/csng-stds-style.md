## Bash Code Formatting and Organization

### 1. Indentation
- Tabs are preferred for indentation.
- Avoid mixing tabs and spaces, particularly spaces preceding tabs.
- Maintain consistent indentation throughout a file.
- Use literal tab characters where Bash requires them.

### 2. Heredocs
- Prefer `<<-` when heredoc indentation is desired.
- Use literal TAB characters for heredoc body indentation and closing delimiters.
- Quote heredoc delimiters (e.g. `<<-'SQL'`) when shell expansion is not wanted.
- Remember that `<<-` strips leading TABs, not spaces.
- Correct Bash syntax takes priority over editor convenience.

### 3. Logical Blocks and Whitespace
- Treat related consecutive commands as cohesive blocks.
- `msg_info` and `msg_ok` naturally bracket operational blocks.
- Avoid blank lines between individual commands belonging to the same operation.
- Use blank lines to separate meaningful sections or changes in responsibility.
- Keep short functions compact; don't introduce whitespace without a readability benefit.
- Medium and large functions should use whitespace according to logical structure and visual balance.

### 4. Function Structure
- Keep function declaration and local variable declarations together as the function header.
- Separate the header from implementation with a blank line where appropriate.
- Keep short functions together as one block.
- Use local variables for function-specific working values.
- Avoid unnecessary vertical expansion.

### 5. Comments and Section Organization

**Major sections**
- Use three-line comment dividers at the file's top level.
- Place major category headings outside functions.
- Examples: Installation, Configuration, Service Management, Database Management, Verification.

**Function-specific comments**
- Place comments inside the function they describe.
- Indent comments to the appropriate function/block level.
- Keep explanatory comments adjacent to the code they document.
- This allows comments to collapse along with their associated function.

### 6. Editor Navigation and Folding
- Organize source files to work naturally with VS Code code folding.
- Keep major sections and function boundaries clear.
- Use nested indentation to represent logical hierarchy.
- Prefer Fold Level 1 for high-level navigation and Fold All when necessary.
- Do not compromise proper Bash syntax or readability to accommodate editor limitations.

### 7. General Formatting Philosophy
- Favor compact, paragraph-like code organization.
- Blank lines should communicate structure, not simply separate every statement.
- Avoid both excessively tall code and excessively wide lines.
- Formatting should support quick scanning and easy identification of logical blocks.
- Apply judgment based on surrounding code rather than rigid whitespace rules.