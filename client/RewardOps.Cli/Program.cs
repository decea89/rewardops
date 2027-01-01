using RewardOps.Data;

try
{
    var db = Rewards.FromEnvironment();
    switch (args)
    {
        case ["award", var player, var key, .. var rest] when rest.Length <= 2:
            await db.AwardAsync(long.Parse(player), key, rest.Length > 0 ? long.Parse(rest[0]) : null,
                rest.ElementAtOrDefault(1));
            Console.WriteLine("Award accepted");
            break;
        case ["spend", var player, var currency, var amount, var reason]:
            await db.SpendAsync(long.Parse(player), currency, long.Parse(amount), reason);
            Console.WriteLine("Spend accepted");
            break;
        case ["balance", var player, var currency]:
            Console.WriteLine(await db.BalanceAsync(long.Parse(player), currency));
            break;
        case ["leaderboard", var region, var currency]:
            foreach (var row in await db.LeaderboardAsync(region, currency))
                Console.WriteLine($"{row.Rank,3}  {row.Alias,-40} {row.Balance}");
            break;
        default:
            Console.Error.WriteLine("""
                award PLAYER EVENT [AMOUNT [REQUEST]]
                spend PLAYER CURRENCY AMOUNT REASON
                balance PLAYER CURRENCY
                leaderboard REGION CURRENCY
                """);
            return 2;
    }
    return 0;
}
catch (Exception ex) when (ex is RewardException or FormatException or OverflowException or InvalidOperationException)
{
    Console.Error.WriteLine(ex.Message.Trim());
    return 1;
}
