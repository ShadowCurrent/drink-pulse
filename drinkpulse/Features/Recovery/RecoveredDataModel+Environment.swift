import SwiftUI

extension EnvironmentValues {
    /// The recovered copies, created by the shell and passed on through `ShellEnvironment`. Nil in
    /// previews that do not set it.
    @Entry var recoveredData: RecoveredDataModel?
}
