$mal = 0
foreach ($c in Get-ChildItem *.cmd) {
    $g = [IO.File]::ReadAllBytes($c.FullName); $m = [regex]::Match([Text.Encoding]::ASCII.GetString($g, 0, 3000), 'a\[0\.\.\((\d+)-1'); if ($m.Success) { $g = $g[0..([int]$m.Groups[1].Value - 1)] }
    $e = $null; [void][Management.Automation.Language.Parser]::ParseInput([Text.Encoding]::UTF8.GetString([byte[]]$g), [ref]$null, [ref]$e)
    if ($e.Count) { $mal = 1; "MAL: $($c.Name)"; $e | Select-Object -First 5 | ForEach-Object { "  $($_.Extent.StartLineNumber): $($_.Message)" } } else { "bien: $($c.Name)" }
}
foreach ($c in Get-ChildItem ayuda\*.ps1) { $e = $null; [void][Management.Automation.Language.Parser]::ParseFile($c.FullName, [ref]$null, [ref]$e); if ($e.Count) { $mal = 1; "MAL: $($c.Name) $($e[0].Extent.StartLineNumber): $($e[0].Message)" } }
exit $mal
