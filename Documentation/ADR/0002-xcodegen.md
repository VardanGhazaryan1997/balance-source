# 2. Generate the Xcode project with XcodeGen

**Status:** accepted, 28 December 2026.

**Context.** Xcode projects can only be edited safely in Xcode, and the developer works on Windows.

**Decision.** Describe the project in `project.yml` and generate `Balance.xcodeproj` on the Mac or in CI. The generated
project is not committed.

**Consequences.** The project can be changed and reviewed as text from Windows. XcodeGen is a build tool only, and nothing
from it ships in the app. If it is ever abandoned, commit the last generated project and delete `project.yml`.
