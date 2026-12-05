using System.Text.Json;

namespace SignalPlanner.MapExport.Sumo;

/// <summary>
/// 一条道路的 SUMO 侧属性（来自专业档 <c>overrides.roads</c>）。
/// <para>只放"路网编辑"里真正有用的两项：<b>名称</b>（net.xml 的 <c>edge name</c>，SUMO GUI 里能看见）
/// 与 <b>优先级</b>（<c>edge priority</c>，决定无信号路口谁让谁）。限速不在这里 ——
/// 它已经在 <c>.spmap</c> 的车道上，改它会动到游戏侧仿真。</para>
/// </summary>
public sealed class SumoRoadAttr
{
    /// <summary>道路名称（空 = 不写）。</summary>
    public string? Name { get; init; }

    /// <summary>道路优先级（null = 不写）。SUMO 里数值大者优先。</summary>
    public int? Priority { get; init; }

    public bool IsEmpty => string.IsNullOrWhiteSpace(Name) && Priority is null;
}

/// <summary>
/// 解析专业档里的 <c>overrides.roads</c>。
/// <para>★ 道路 id <b>不需要</b>翻译：<c>.spmap</c> 的 <c>lanes[].road</c> 不参与 <c>renumber()</c>，
/// 存盘前后是同一个数（见 <c>Doc.renumber</c> 的注释）。</para>
/// <para>解析失败一律当"没有"，不抛异常 —— 导出不能因为一份坏掉的专业档而整个失败。</para>
/// </summary>
public static class SumoRoadOverrides
{
    public static Dictionary<int, SumoRoadAttr> Parse(string? profileJson)
    {
        var result = new Dictionary<int, SumoRoadAttr>();
        if (string.IsNullOrWhiteSpace(profileJson))
        {
            return result;
        }

        try
        {
            using JsonDocument doc = JsonDocument.Parse(profileJson, new JsonDocumentOptions
            {
                CommentHandling = JsonCommentHandling.Skip,
                AllowTrailingCommas = true,
            });

            if (doc.RootElement.ValueKind != JsonValueKind.Object ||
                !doc.RootElement.TryGetProperty("overrides", out JsonElement overrides) ||
                overrides.ValueKind != JsonValueKind.Object ||
                !overrides.TryGetProperty("roads", out JsonElement roads) ||
                roads.ValueKind != JsonValueKind.Array)
            {
                return result;
            }

            foreach (JsonElement row in roads.EnumerateArray())
            {
                if (row.ValueKind != JsonValueKind.Object ||
                    !row.TryGetProperty("road", out JsonElement roadElement) ||
                    !roadElement.TryGetInt32(out int roadId))
                {
                    continue;
                }

                string? name = null;
                if (row.TryGetProperty("name", out JsonElement nameElement) &&
                    nameElement.ValueKind == JsonValueKind.String)
                {
                    string? raw = nameElement.GetString();
                    name = string.IsNullOrWhiteSpace(raw) ? null : raw;
                }

                int? priority = null;
                if (row.TryGetProperty("priority", out JsonElement priorityElement) &&
                    priorityElement.ValueKind == JsonValueKind.Number &&
                    priorityElement.TryGetInt32(out int priorityValue))
                {
                    priority = priorityValue;
                }

                var attr = new SumoRoadAttr { Name = name, Priority = priority };
                if (!attr.IsEmpty)
                {
                    result[roadId] = attr;
                }
            }
        }
        catch (JsonException)
        {
            // 坏 JSON：当作没有道路属性（调用方本来就只把它当"锦上添花"）
        }

        return result;
    }
}
