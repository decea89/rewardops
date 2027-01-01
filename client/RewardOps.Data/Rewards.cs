using Oracle.ManagedDataAccess.Client;

namespace RewardOps.Data;

public class RewardException(OracleException cause) : Exception(cause.Message.Split('\n')[0], cause)
{
    public int Code => -cause.Number;
}

public sealed class ConflictException(OracleException cause) : RewardException(cause);
public sealed class InsufficientFundsException(OracleException cause) : RewardException(cause);
public sealed class ValidationException(OracleException cause) : RewardException(cause);
public record Standing(long PlayerId, string Alias, long Balance, int Rank);

public sealed class Rewards(string connectionString)
{
    public static Rewards FromEnvironment() => new(Environment.GetEnvironmentVariable("REWARDOPS_CONNECTION")
        ?? throw new InvalidOperationException("Set REWARDOPS_CONNECTION first."));

    public Task AwardAsync(long player, string key, long? amount = null, string? request = null) =>
        Execute("BEGIN ro_rewards_pkg.award(:player,:event_key,:amount,:request_id); END;",
            ("player", player), ("event_key", key), ("amount", amount), ("request_id", request));

    public Task SpendAsync(long player, string currency, long amount, string reason) =>
        Execute("BEGIN ro_rewards_pkg.spend(:player,:currency,:amount,:reason); END;",
            ("player", player), ("currency", currency), ("amount", amount), ("reason", reason));

    public async Task<long> BalanceAsync(long player, string currency) =>
        await WithCommand("SELECT ro_rewards_pkg.get_balance(:player,:currency) FROM dual",
            async cmd => Convert.ToInt64(await cmd.ExecuteScalarAsync()), ("player", player), ("currency", currency));

    public Task<List<Standing>> LeaderboardAsync(string region, string currency) =>
        WithCommand("""
            SELECT player_id, alias, balance, rank_no FROM ro_leaderboard_v
            WHERE region = :region AND currency = :currency AND row_no <= 10 ORDER BY row_no
            """, async cmd =>
        {
            var results = new List<Standing>();
            using var reader = await cmd.ExecuteReaderAsync();
            while (await reader.ReadAsync())
                results.Add(new(reader.GetInt64(0), reader.GetString(1), reader.GetInt64(2), reader.GetInt32(3)));
            return results;
        }, ("region", region), ("currency", currency));

    private Task Execute(string sql, params (string Name, object? Value)[] parameters) =>
        WithCommand(sql, async cmd =>
        {
            using var transaction = cmd.Connection.BeginTransaction();
            var count = await cmd.ExecuteNonQueryAsync();
            await transaction.CommitAsync();
            return count;
        }, parameters);

    private async Task<T> WithCommand<T>(string sql, Func<OracleCommand, Task<T>> run,
        params (string Name, object? Value)[] parameters)
    {
        using var connection = new OracleConnection(connectionString);
        await connection.OpenAsync();
        using var command = new OracleCommand(sql, connection) { BindByName = true };
        foreach (var (name, value) in parameters)
        {
            var type = value is long || name == "amount" ? OracleDbType.Int64 : OracleDbType.Varchar2;
            command.Parameters.Add(name, type).Value = value ?? DBNull.Value;
        }
        try { return await run(command); }
        catch (OracleException ex) when (ex.Number is >= 20001 and <= 20007)
        {
            throw ex.Number switch
            {
                20002 => new ConflictException(ex),
                20005 => new InsufficientFundsException(ex),
                _ => new ValidationException(ex)
            };
        }
    }
}
