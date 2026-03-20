function Get-PixelCatConfig {
    [pscustomobject]@{
        Scale = 4.8
        BottomMargin = 6
        VerticalOffset = 12
        TickMs = 33
        BaseMovementSpeed = 52
        Behavior = [pscustomobject]@{
            IdleDecisionSeconds = @(2.5, 5.5)
            WalkDurationSeconds = @(1.2, 3.0)
            SleepDurationSeconds = @(4.0, 9.0)
            SleepChanceFromIdle = 0.18
            ContinueIdleChance = 0.32
        }
    }
}

Export-ModuleMember -Function Get-PixelCatConfig
