# Reports which Balance development tools are installed on Windows. Changes nothing.
$tools = @(
    @{ Name = 'Git'; Command = 'git'; Needed = 'Required' },
    @{ Name = 'Swift'; Command = 'swift'; Needed = 'Optional: run package tests on Windows' },
    @{ Name = 'Docker'; Command = 'docker'; Needed = 'Optional: run package tests in a Linux container' },
    @{ Name = 'VS Code'; Command = 'code'; Needed = 'Optional: editor with the Swift extension' },
    @{ Name = 'GitHub CLI'; Command = 'gh'; Needed = 'Optional: download CI screenshots' }
)
$tools | ForEach-Object {
    $found = Get-Command $_.Command -ErrorAction SilentlyContinue
    $version = if ($found) { (& $_.Command --version 2>&1 | Select-Object -First 1) } else { 'not found' }
    [PSCustomObject]@{ Tool = $_.Name; Version = "$version"; Purpose = $_.Needed }
} | Format-Table -AutoSize -Wrap
