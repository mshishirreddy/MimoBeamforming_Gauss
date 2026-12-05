$ErrorActionPreference = 'Stop'

$ProjectRoot = 'C:\FPGA\Minipro\conventional_hil'
$AppDirectory = Join-Path $ProjectRoot 'firmware\vitis_workspace\conventional_uart_server'
$DebugDirectory = Join-Path $AppDirectory 'Debug'
$PlatformDirectory = Join-Path $ProjectRoot 'firmware\vitis_workspace\conventional_timing_fixed_platform\export\conventional_timing_fixed_platform\sw\conventional_timing_fixed_platform\standalone_domain'
$SourceXsa = Join-Path $ProjectRoot 'hardware\conventional_timing_fixed_20261029.xsa'
$PlatformXsa = Join-Path $ProjectRoot 'firmware\vitis_workspace\conventional_timing_fixed_platform\hw\conventional_timing_fixed_20261029.xsa'
$ExportedPlatformXsa = Join-Path $ProjectRoot 'firmware\vitis_workspace\conventional_timing_fixed_platform\export\conventional_timing_fixed_platform\hw\conventional_timing_fixed_20261029.xsa'
$BspInclude = Join-Path $PlatformDirectory 'bspinclude\include'
$BspLibrary = Join-Path $PlatformDirectory 'bsplib\lib'
$Compiler = 'C:\Xilinx\Vitis\2022.1\gnu\aarch32\nt\gcc-arm-none-eabi\bin\arm-none-eabi-gcc.exe'
$SizeTool = 'C:\Xilinx\Vitis\2022.1\gnu\aarch32\nt\gcc-arm-none-eabi\bin\arm-none-eabi-size.exe'

if (!(Test-Path -LiteralPath $Compiler)) { throw "ARM compiler not found: $Compiler" }
if (!(Test-Path -LiteralPath $SourceXsa) -or !(Test-Path -LiteralPath $PlatformXsa) -or !(Test-Path -LiteralPath $ExportedPlatformXsa)) { throw 'Current XSA or generated platform copy is missing' }
if (!(Test-Path -LiteralPath $BspInclude)) { throw "Generated BSP headers not found: $BspInclude" }
if (!(Test-Path -LiteralPath $BspLibrary)) { throw "Generated BSP libraries not found: $BspLibrary" }
$sourceHash = (Get-FileHash -LiteralPath $SourceXsa -Algorithm SHA256).Hash
$platformHash = (Get-FileHash -LiteralPath $PlatformXsa -Algorithm SHA256).Hash
 $exportedPlatformHash = (Get-FileHash -LiteralPath $ExportedPlatformXsa -Algorithm SHA256).Hash
if ($sourceHash -ne $platformHash -or $sourceHash -ne $exportedPlatformHash) { throw 'Generated Vitis platform was not built from the current project XSA' }
Write-Output "XSA_MATCH_SHA256=$sourceHash"

Push-Location $DebugDirectory
try {
    $Common = @('-Wall','-O0','-g3','-c','-fmessage-length=0','-mcpu=cortex-a9','-mfpu=vfpv3','-mfloat-abi=hard',"-I$BspInclude",'-MMD','-MP')
    & $Compiler @Common '-MFsrc\conventional_protocol.d' '-MTsrc\conventional_protocol.o' '-o' 'src\conventional_protocol.o' '..\src\conventional_protocol.c'
    if ($LASTEXITCODE -ne 0) { throw "Protocol compilation failed with exit code $LASTEXITCODE" }
    & $Compiler @Common '-MFsrc\main.d' '-MTsrc\main.o' '-o' 'src\main.o' '..\src\main.c'
    if ($LASTEXITCODE -ne 0) { throw "Application compilation failed with exit code $LASTEXITCODE" }

    $Link = @('-mcpu=cortex-a9','-mfpu=vfpv3','-mfloat-abi=hard','-Wl,-build-id=none','-specs=Xilinx.spec',
        '-Wl,-T','-Wl,../src/lscript.ld',"-L$BspLibrary",'-o','conventional_uart_server.elf',
        'src\conventional_protocol.o','src\main.o','-Wl,--start-group,-lxil,-lgcc,-lc,--end-group')
    & $Compiler @Link
    if ($LASTEXITCODE -ne 0) { throw "ELF link failed with exit code $LASTEXITCODE" }
    & $SizeTool 'conventional_uart_server.elf'
    if ($LASTEXITCODE -ne 0) { throw "ELF size inspection failed with exit code $LASTEXITCODE" }
    Write-Output "Built $DebugDirectory\conventional_uart_server.elf"
}
finally {
    Pop-Location
}
