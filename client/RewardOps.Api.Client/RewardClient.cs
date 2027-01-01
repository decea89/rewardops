using System.Net;
using System.Net.Http.Json;
using System.Text.Json;

namespace RewardOps.Api.Client;

public record Balance(long PlayerId, string Currency, long BalanceAmount);
public record Leader(long PlayerId, string Alias, long Balance, int RankNo);
public record Grant(long PlayerId, string EventKey, long? Amount = null, string? RequestId = null);

public sealed class RewardClient(HttpClient http)
{
    private static readonly JsonSerializerOptions Json = new() { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };
    private sealed record Page<T>(T[] Items);

    public Task<Balance[]> BalancesAsync(long id, CancellationToken ct = default) =>
        GetItems<Balance>($"players/{id}/balance", ct);

    public Task<Leader[]> LeaderboardAsync(string region, CancellationToken ct = default) =>
        GetItems<Leader>("leaderboard/" + Uri.EscapeDataString(region), ct);

    public async Task<HttpStatusCode> AwardAsync(Grant grant, CancellationToken ct = default)
    {
        using var response = await http.PostAsJsonAsync("grants", grant, Json, ct);
        if (response.StatusCode is not (HttpStatusCode.Conflict or HttpStatusCode.BadRequest))
            response.EnsureSuccessStatusCode();
        return response.StatusCode;
    }

    private async Task<T[]> GetItems<T>(string path, CancellationToken ct) =>
        (await http.GetFromJsonAsync<Page<T>>(path, Json, ct))?.Items
            ?? throw new JsonException("Missing ORDS items.");
}
