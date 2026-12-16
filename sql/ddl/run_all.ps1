<#
 P2.05 - Chạy DDL 01..06, bộ kiểm thử ràng buộc của nhóm và 99_kiem_tra_schema.sql; ghi log vào docs/evidence.
 Dùng:  powershell -File run_all.ps1 [-Server localhost] [-DbName CSDLNC_FITLIFE_HUB] [-TrustServerCertificate]
 sqlcmd chạy với -E -b -I -f 65001 -W (-I bắt buộc: sqlcmd mặc định tắt QUOTED_IDENTIFIER, lỗi 1934 với filtered index).
 -DbName mặc định CSDLNC_FITLIFE_HUB: chạy thẳng file gốc. Nếu khác, mỗi file được chép ra bản tạm với
 "USE CSDLNC_FITLIFE_HUB", DB_ID(N'CSDLNC_FITLIFE_HUB'), "CREATE DATABASE CSDLNC_FITLIFE_HUB" đổi sang tên đã cho (file gốc không bị sửa).
 File thiếu: in "THIẾU" rồi bỏ qua. SQL lỗi thật: dừng, mã thoát 1.
 Script không DROP CSDL; chạy lại nhiều lần được vì DDL bỏ qua đối tượng đã có.
#>
param(
    [string]$Server = 'localhost',
    [string]$DbName = 'CSDLNC_FITLIFE_HUB',
    # sqlcmd -C: tin chứng chỉ tự ký của SQL Server cục bộ (chỉ dùng cho server của chính mình)
    [switch]$TrustServerCertificate
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
if ($DbName -notmatch '^[A-Za-z0-9_]+$') { throw "DbName chỉ gồm chữ, số, dấu gạch dưới: $DbName" }
$DbGoc  = 'CSDLNC_FITLIFE_HUB'
$SqlDir = $PSScriptRoot
$TestDir = Join-Path $SqlDir '..\tests'
$EvDir  = Join-Path $SqlDir '..\..\docs\evidence'
if (-not (Test-Path $EvDir)) { New-Item -ItemType Directory -Path $EvDir | Out-Null }
$EvDir  = (Resolve-Path $EvDir).Path
$Log    = Join-Path $EvDir ('P2.05_log_{0:yyyyMMdd_HHmm}.txt' -f (Get-Date))

# Thứ tự khóa ngoại: tên hiển thị, đường dẫn file, có truyền -d CSDL hay không (bước 01 tự tạo CSDL nên không).
$Steps = @(
    @{ Ten='01 Danh mục (CHINHANH, DICHVU, GOI, SANPHAM, TONKHO)';   File=(Join-Path $SqlDir '01_ddl_danhmuc.sql');          UseDb=$false },
    @{ Ten='02 NHANVIEN, LICHSU_CONGTAC (+LG30)';                     File=(Join-Path $SqlDir '02_ddl_nhanvien.sql');         UseDb=$true  },
    @{ Ten='03 QUYTAC_HANG, HOIVIEN';                                 File=(Join-Path $SqlDir '03_ddl_hoivien.sql');          UseDb=$true  },
    @{ Ten='04 HOADON, CHITIET_HOADON';                              File=(Join-Path $SqlDir '04_ddl_hoadon.sql');           UseDb=$true  },
    @{ Ten='05 DIEUKIEN_CAPGOI, SOHUU_GOI, QUYEN_DICHVU';             File=(Join-Path $SqlDir '05_ddl_quyen_goi.sql');        UseDb=$true  },
    @{ Ten='06 LICHHEN, CHECKIN';                                   File=(Join-Path $SqlDir '06_ddl_lichhen_checkin.sql');  UseDb=$true  },
    @{ Ten='Kiểm thử ràng buộc DDL (nhóm)';                          File=(Join-Path $TestDir 'kiem_tra_ddl_rang_buoc.sql'); UseDb=$true  },
    @{ Ten='99 Kiểm tra schema';                                    File=(Join-Path $SqlDir '99_kiem_tra_schema.sql');      UseDb=$true  }
)

$sb = New-Object System.Text.StringBuilder
function Add-Log([string]$s) { [void]$sb.AppendLine($s); Write-Host $s }
function Save-Log { [IO.File]::WriteAllText($Log, $sb.ToString(), (New-Object System.Text.UTF8Encoding($true))) }

Add-Log ("P2.05 run_all  {0:yyyy-MM-dd HH:mm:ss}  Server={1}  DbName={2}" -f (Get-Date), $Server, $DbName)
$exit = 0
$missing = @()
foreach ($st in $Steps) {
    $file = $st.File
    if (-not (Test-Path $file)) {
        $msg = "THIẾU: {0}" -f (Split-Path $file -Leaf)
        $missing += $msg
        Add-Log ""; Add-Log $msg
        continue
    }
    Add-Log ""; Add-Log ("##### {0}  <-  {1}" -f $st.Ten, (Split-Path $file -Leaf))
    $run = $file; $copy = $null
    if ($DbName -ne $DbGoc) {
        $txt = [IO.File]::ReadAllText($file, [Text.Encoding]::UTF8)
        $txt = $txt -replace "USE\s+\[?$DbGoc\]?", "USE [$DbName]"
        $txt = $txt -replace "DB_ID\(N'$DbGoc'\)", "DB_ID(N'$DbName')"
        $txt = $txt -replace "CREATE DATABASE\s+\[?$DbGoc\]?", "CREATE DATABASE [$DbName]"
        $copy = Join-Path ([IO.Path]::GetTempPath()) ('p205_{0}_{1}' -f ([guid]::NewGuid().ToString('N').Substring(0,8)), (Split-Path $file -Leaf))
        [IO.File]::WriteAllText($copy, $txt, (New-Object System.Text.UTF8Encoding($true)))
        $run = $copy
    }
    $tmp = [IO.Path]::GetTempFileName()
    $sqlArgs = @('-S', $Server, '-E', '-b', '-I', '-f', '65001', '-W', '-i', $run, '-o', $tmp)
    if ($TrustServerCertificate) { $sqlArgs += '-C' }
    if ($st.UseDb) { $sqlArgs += @('-d', $DbName) }
    & sqlcmd @sqlArgs
    $code = $LASTEXITCODE
    $out = [IO.File]::ReadAllText($tmp, [Text.Encoding]::UTF8)
    Remove-Item $tmp -ErrorAction SilentlyContinue
    if ($copy) { Remove-Item $copy -ErrorAction SilentlyContinue }
    [void]$sb.AppendLine($out.TrimEnd()); Write-Host $out.TrimEnd()
    if ($code -ne 0) {
        Add-Log ("LỖI SQL ở {0} (sqlcmd mã thoát {1}). Dừng." -f (Split-Path $file -Leaf), $code)
        $exit = 1; break
    }
}
Add-Log ""
if ($missing.Count -gt 0) { Add-Log "Tổng hợp file còn thiếu:"; $missing | ForEach-Object { Add-Log ("  " + $_) } }
Add-Log ("Mã thoát: {0}" -f $exit)
Save-Log
Write-Host "Log: $Log"
exit $exit
