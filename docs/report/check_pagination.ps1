param(
  [string]$Docx = "C:\Projects\Prj\FixLoop_Project_IV_Report.docx",
  [string]$OutJson = "$env:TEMP\fixloop_pagination.json",
  [string]$OutPdf = "$env:TEMP\fixloop_pagination.pdf"
)
$ErrorActionPreference = "Stop"
$tmpDoc = Join-Path $env:TEMP "fixloop_pagination_check.docx"
Copy-Item -LiteralPath $Docx -Destination $tmpDoc -Force

$word = New-Object -ComObject Word.Application
$word.Visible = $false
$word.DisplayAlerts = 0
$word.ScreenUpdating = $false
try {
  $doc = $word.Documents.Open($tmpDoc, $false, $true)
  $doc.Repaginate()
  $pages = $doc.ComputeStatistics(2)   # wdStatisticPages
  $pageHeight = $doc.PageSetup.PageHeight
  $pageWidth = $doc.PageSetup.PageWidth

  $tables = @()
  for ($i = 1; $i -le $doc.Tables.Count; $i++) {
    $t = $doc.Tables.Item($i)
    $startPage = $t.Rows.Item(1).Range.Information(3)
    $endPage = $t.Range.Information(3)
    $splitRows = @()
    for ($r = 1; $r -le $t.Rows.Count; $r++) {
      $row = $t.Rows.Item($r)
      $rp = $row.Range.Information(3)
      # a row whose range ends on another page is split across pages
      $rowStart = $row.Range.Start
      $rowEnd = $row.Range.End
      $probe = $doc.Range($rowStart, $rowEnd)
      $endOfRowPage = $probe.Information(3)
      if ($endOfRowPage -ne $rp) {
        $firstCell = ($row.Cells.Item(1).Range.Text -replace "[`r`a]", "")
        $splitRows += @{ row = $r; fromPage = $rp; toPage = $endOfRowPage; firstCell = $firstCell }
      }
    }
    $tables += @{
      index = $i
      rows = $t.Rows.Count
      startPage = $startPage
      endPage = $endPage
      spansPages = ($startPage -ne $endPage)
      splitRows = $splitRows
    }
  }

  # headings and whether the following content starts on a later page
  $heads = @()
  for ($i = 1; $i -le $doc.Paragraphs.Count; $i++) {
    $p = $doc.Paragraphs.Item($i)
    $styleName = $p.Style.NameLocal
    if ($styleName -like "Heading*") {
      $page = $p.Range.Information(3)
      $yTop = $p.Range.Information(6)  # wdVerticalPositionRelativeToPage
      $yBottom = $p.Range.Information(6) + $p.Range.Information(10)  # + wdVerticalPositionRelativeToTextBoundary? fallback
      $nextPage = $null
      if ($i -lt $doc.Paragraphs.Count) {
        $nextPage = $doc.Paragraphs.Item($i + 1).Range.Information(3)
      }
      $heads += @{
        index = $i
        style = $styleName
        text = (($p.Range.Text -replace "[`r`a]", "").Substring(0, [Math]::Min(70, ($p.Range.Text -replace "[`r`a]", "").Length)))
        page = $page
        bottomOffset = [int]$yTop
        nextOnPage = $nextPage
      }
    }
  }

  $doc.ExportAsFixedFormat($OutPdf, 17)  # wdExportFormatPDF
  $doc.Close($false)

  $result = @{
    pages = $pages
    pageHeight = $pageHeight
    pageWidth = $pageWidth
    tables = $tables
    headings = $heads
  }
  $result | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $OutJson -Encoding UTF8
  "PAGES=$pages"
} finally {
  $word.Quit()
  [System.Runtime.InteropServices.Marshal]::ReleaseComObject($word) | Out-Null
}
