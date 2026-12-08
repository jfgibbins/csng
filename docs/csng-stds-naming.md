# CSNG Style Standards

## 1. Indentation

- Tabs are preferred for indentation.
- Avoid mixing tabs and spaces, especially spaces before a tab.
- Keep indentation consistent within each file.
- Use literal TAB characters where Bash heredoc syntax requires them.

## 2. Heredocs

- Prefer `<<-` when an indented heredoc improves readability.
- With `<<-`, indent heredoc body lines and the closing delimiter using literal TAB characters; Bash strips leading TABs, not spaces.
- Quote the delimiter (for example, `<<-'SQL'`) when shell expansion is not wanted.
- Correct Bash syntax takes priority over editor convenience.

## 3. Logical blocks and whitespace

- Treat related consecutive commands as cohesive blocks.
- `msg_info` and `msg_ok` naturally bracket operational blocks.
- Do not insert blank lines between every command in one operation.
- Use blank lines to separate meaningful sections or changes in responsibility.
- Keep short functions compact; do not add whitespace without a readability benefit.
- For medium and large functions, use whitespace according to logical structure and surrounding visual context.
- Avoid both excessively tall code and excessively wide lines.

## 4. Function layout

- Keep the function declaration and its local declarations together as the function header.
- A blank line may separate the header from the implementation when it improves scanning.
- Very short functions should remain a single compact block.
- Use lowercase local variable names and the agreed uppercase convention for globals.
- Choose whitespace by readability, not by a rigid template.

## 5. Comments and section organization

### Major sections

- Use three-line comment dividers for major top-level sections.
- Keep major section headings outside functions.
- Examples include Installation, Configuration, Service Management, Database Management, Maintenance, and Verification.

### Function-specific comments

- Put comments explaining a function's implementation inside that function.
- Indent comments to the appropriate function or block level.
- Keep explanatory comments adjacent to the code they describe.
- This keeps comments attached to the implementation when folding the function in the editor.

## 6. Editor navigation and folding

- Organize source files so VS Code folding provides useful navigation.
- Keep major sections and function boundaries clear.
- Use indentation to show logical nesting.
- `Fold Level 1` is useful for a high-level view; `Fold All` is available when a fully collapsed view is wanted.
- Do not compromise proper Bash syntax or readability to accommodate editor limitations.

## 7. General philosophy

- Favor compact, paragraph-like code organization.
- Blank lines communicate meaningful structure; they are not required between individual statements.
- Formatting should make logical blocks easy to scan and locate.
- Treat these examples as guidance, not a rigid whitespace specification. Surrounding code and visual balance matter.
