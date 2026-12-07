# Run in PowerShell: .\yield_model.ps1
# Optionally add the Minecraft challenger and stress-test the two Cfx baskets.
param(
    [switch]$IncludeMinecraft,
    [ValidateRange(1, 100000)]
    [int]$CfxBaseBasket = 600
)

$revenueRamp = @(0, 0, 0.25, 0.75, 1, 1, 1, 1, 1, 1, 1, 1)
$equivalentMonths = ($revenueRamp | Measure-Object -Sum).Sum
$robloxBahtPerGrossRobux = 0.70 * 0.0038 * 34 * 0.98

$platforms = @(
    @{
        Name = 'FiveM'; Setup = 70000; MonthlyCost = 42000; BahtPerUnit = 0.80
        Scenarios = @(
            @{ Name = 'Downside'; Mau = 350; PayerRate = 0.03; Spend = 450 }
            @{ Name = 'Base'; Mau = 1500; PayerRate = 0.07; Spend = $CfxBaseBasket }
            @{ Name = 'Upside'; Mau = 4000; PayerRate = 0.10; Spend = 750 }
        )
    }
    @{
        Name = 'RedM'; Setup = 65000; MonthlyCost = 35000; BahtPerUnit = 0.88
        Scenarios = @(
            @{ Name = 'Downside'; Mau = 150; PayerRate = 0.04; Spend = 450 }
            @{ Name = 'Base'; Mau = 650; PayerRate = 0.08; Spend = $CfxBaseBasket }
            @{ Name = 'Upside'; Mau = 1800; PayerRate = 0.11; Spend = 750 }
        )
    }
    @{
        Name = 'Roblox'; Setup = 90000; MonthlyCost = 40000; BahtPerUnit = $robloxBahtPerGrossRobux
        Scenarios = @(
            @{ Name = 'Downside'; Mau = 3500; PayerRate = 0.01; Spend = 350 }
            @{ Name = 'Base'; Mau = 30000; PayerRate = 0.025; Spend = 550 }
            @{ Name = 'Upside'; Mau = 100000; PayerRate = 0.035; Spend = 750 }
        )
    }
)

if ($IncludeMinecraft) {
    $platforms += @{
        Name = 'Minecraft'; Setup = 35000; MonthlyCost = 24000; BahtPerUnit = 0.90
        Scenarios = @(@{ Name = 'Base'; Mau = 1800; PayerRate = 0.05; Spend = 199 })
    }
}

foreach ($platform in $platforms) {
    $yearCost = $platform.Setup + $revenueRamp.Count * $platform.MonthlyCost
    $base = $platform.Scenarios | Where-Object Name -eq 'Base'
    $bahtPerUser = $base.PayerRate * $base.Spend * $platform.BahtPerUnit
    foreach ($scenario in $platform.Scenarios) {
        $receipts = $scenario.Mau * $scenario.PayerRate * $scenario.Spend * $platform.BahtPerUnit
        $resultsByLag = foreach ($lag in 0..2) {
            $balance = -$platform.Setup
            $lowestBalance = $balance
            for ($month = 0; $month -lt $revenueRamp.Count; $month++) {
                $monthReceipts = 0
                if ($month -ge $lag) {
                    $monthReceipts = $revenueRamp[$month - $lag] * $receipts
                }
                $balance += $monthReceipts - $platform.MonthlyCost
                $lowestBalance = [Math]::Min($lowestBalance, $balance)
            }
            @{ YearResult = $balance; PeakFunding = -$lowestBalance }
        }
        $yearResult = $resultsByLag[0].YearResult
        [pscustomobject]@{
            Platform = $platform.Name
            Scenario = $scenario.Name
            MonthlyReceipts = [Math]::Round($receipts)
            MonthlyResult = [Math]::Round($receipts - $platform.MonthlyCost)
            YearResult = [Math]::Round($yearResult)
            YearROI = '{0:P1}' -f ($yearResult / $yearCost)
            PeakFunding = [Math]::Round($resultsByLag[0].PeakFunding)
            PeakFundingWithOneMonthLag = [Math]::Round($resultsByLag[1].PeakFunding)
            PeakFundingWithTwoMonthsLag = [Math]::Round($resultsByLag[2].PeakFunding)
            MonthlyBreakEvenMAU = [Math]::Ceiling($platform.MonthlyCost / $bahtPerUser)
            MonthlyMAUWithGrowthAndDistribution = [Math]::Ceiling(($platform.MonthlyCost + 40000) / $bahtPerUser)
            YearBreakEvenMAU = [Math]::Ceiling($yearCost / ($equivalentMonths * $bahtPerUser))
            YearBreakEvenMAUWithReinvestment = [Math]::Ceiling(($yearCost + 10000 * $revenueRamp.Count) / ($equivalentMonths * $bahtPerUser))
            YearBreakEvenMAUWithOneMonthLag = [Math]::Ceiling($yearCost / (($equivalentMonths - $revenueRamp[-1]) * $bahtPerUser))
        }
    }
}
