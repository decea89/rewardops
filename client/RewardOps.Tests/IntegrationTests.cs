using System.Net;
using System.Net.Http.Headers;
using Oracle.ManagedDataAccess.Client;
using RewardOps.Api.Client;
using RewardOps.Data;

namespace RewardOps.Tests;

public sealed class IntegrationTests
{
    private readonly string connectionString = Environment.GetEnvironmentVariable("REWARDOPS_CONNECTION")
        ?? throw new InvalidOperationException("Run make test-client against the seeded database.");
    private readonly Rewards rewards = Rewards.FromEnvironment();

    private async Task<long> NewPlayer()
    {
        using var db = new OracleConnection(connectionString);
        await db.OpenAsync();
        using var cmd = new OracleCommand("""
            BEGIN ro_player_pkg.create_player(:name, 'ES', :id); COMMIT; END;
            """, db);
        cmd.Parameters.Add("name", OracleDbType.Varchar2).Value = "NET_" + Guid.NewGuid().ToString("N");
        var id = cmd.Parameters.Add("id", OracleDbType.Int64);
        id.Direction = System.Data.ParameterDirection.Output;
        await cmd.ExecuteNonQueryAsync();
        return long.Parse(id.Value.ToString()!);
    }

    [Fact]
    public async Task ParallelRetriesCreditOnlyOnce()
    {
        var id = await NewPlayer();
        var key = Guid.NewGuid().ToString();
        await Task.WhenAll(rewards.AwardAsync(id, "WELCOME", 70, key), rewards.AwardAsync(id, "WELCOME", 70, key));
        Assert.Equal(70, await rewards.BalanceAsync(id, "GOLD"));
        await Assert.ThrowsAsync<ConflictException>(() => rewards.AwardAsync(id, "WELCOME", 71, key));
    }

    [Fact]
    public async Task InvalidInputLeavesWalletUntouched()
    {
        var id = await NewPlayer();
        await Assert.ThrowsAsync<ValidationException>(() => rewards.AwardAsync(id, "WELCOME", -1));
        Assert.Equal(0, await rewards.BalanceAsync(id, "GOLD"));
    }

    [Fact]
    public async Task BalanceReflectsCommittedDebit()
    {
        var id = await NewPlayer();
        await rewards.AwardAsync(id, "WELCOME");
        await rewards.SpendAsync(id, "GOLD", 30, "shop");
        Assert.Equal(70, await rewards.BalanceAsync(id, "GOLD"));
        Assert.Equal(0, await rewards.BalanceAsync(id, "GEMS"));
    }

    [Fact]
    public async Task LeaderboardIsRanked()
    {
        var rows = await rewards.LeaderboardAsync("ES", "GOLD");
        Assert.Equal(10, rows.Count);
        Assert.Equal(1, rows[0].Rank);
        Assert.Equal(rows.OrderByDescending(r => r.Balance).ThenBy(r => r.PlayerId), rows);
    }

    [Fact]
    public async Task SecondSpendWaitsThenSeesCommittedBalance()
    {
        var id = await NewPlayer();
        await rewards.AwardAsync(id, "WELCOME", 100);
        using var first = new OracleConnection(connectionString);
        await first.OpenAsync();
        using var transaction = first.BeginTransaction();
        using var debit = new OracleCommand("BEGIN ro_rewards_pkg.spend(:id,'GOLD',80,'A'); END;", first);
        debit.Parameters.Add("id", OracleDbType.Int64).Value = id;
        await debit.ExecuteNonQueryAsync();

        var second = rewards.SpendAsync(id, "GOLD", 80, "B");
        // Observe an actual lock wait instead of relying on a delay or task scheduling.
        using var waiters = new OracleCommand("""
            SELECT COUNT(*) FROM v$session
            WHERE blocking_session = TO_NUMBER(SYS_CONTEXT('USERENV','SID'))
              AND event = 'enq: TX - row lock contention'
            """, first);
        using var deadline = new CancellationTokenSource(TimeSpan.FromSeconds(15));
        while (Convert.ToInt32(await waiters.ExecuteScalarAsync()) == 0)
            await Task.Delay(50, deadline.Token);
        Assert.False(second.IsCompleted);
        await transaction.CommitAsync();
        await Assert.ThrowsAsync<InsufficientFundsException>(() => second);
        Assert.Equal(20, await rewards.BalanceAsync(id, "GOLD"));
        using var check = new OracleCommand("SELECT COUNT(*) FROM ro_reconciliation_v WHERE player_id = :id", first);
        check.Parameters.Add("id", OracleDbType.Int64).Value = id;
        Assert.Equal(0, Convert.ToInt32(await check.ExecuteScalarAsync()));
    }

    [Fact]
    [Trait("Service", "ORDS")]
    public async Task LiveApi()
    {
        using var http = new HttpClient { BaseAddress = new Uri(
            Environment.GetEnvironmentVariable("REWARDOPS_TEST_HTTP") ?? "http://localhost:8181/ords/rewardops/v1/") };
        http.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer",
            Environment.GetEnvironmentVariable("REWARDOPS_TOKEN") ?? throw new InvalidOperationException("Run make ords"));
        var client = new RewardClient(http);
        var id = await NewPlayer();
        var grant = new Grant(id, "WELCOME", 100);
        Assert.Equal(HttpStatusCode.Created, await client.AwardAsync(grant));
        Assert.Equal(HttpStatusCode.OK, await client.AwardAsync(grant));
        Assert.Equal(HttpStatusCode.Conflict, await client.AwardAsync(grant with { Amount = 101 }));
        Assert.Contains(await client.BalancesAsync(id), b => b.Currency == "GOLD" && b.BalanceAmount == 100);
        Assert.Equal(10, (await client.LeaderboardAsync("ES")).Length);
    }
}
