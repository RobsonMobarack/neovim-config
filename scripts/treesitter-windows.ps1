
<#
.SYNOPSIS
    Starts Neovim with LLVM-MinGW for Tree-sitter maintenance.

.DESCRIPTION
    Configures the compiler environment temporarily.
    Existing environment variables are restored when Neovim exits.

    This script does not modify the system PATH or install software.
#>

$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    throw "This script is intended for Windows."
}

$compiler = Get-Command `
    "x86_64-w64-mingw32-clang.exe" `
    -ErrorAction SilentlyContinue |
    Select-Object -First 1

if (-not $compiler) {
    throw "LLVM-MinGW compiler not found in PATH."
}

$nvim = Get-Command "nvim.exe" -ErrorAction Stop

$previousCC = $env:CC
$previousCFlags = $env:CFLAGS

try {
    $env:CC = $compiler.Source
    $env:CFLAGS = "--target=x86_64-w64-windows-gnu"

    Write-Host ""
    Write-Host "Tree-sitter compiler environment"
    Write-Host "--------------------------------"
    Write-Host "CC:     $env:CC"
    Write-Host "CFLAGS: $env:CFLAGS"
    Write-Host ""

    Write-Host "Available maintenance commands:"
    Write-Host "  :TSInstall <language>"
    Write-Host "  :TSUpdate"
    Write-Host "  :checkhealth nvim-treesitter"
    Write-Host ""

    & $nvim.Source

    if ($LASTEXITCODE -ne 0) {
        throw "Neovim exited with code $LASTEXITCODE."
    }
} finally {
    $env:CC = $previousCC
    $env:CFLAGS = $previousCFlags
}

