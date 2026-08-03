using System.Text.Json;
using System.Text.Json.Serialization;

namespace HttpDataParser
{
    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum ParseStatus
    {
        Success,
        Error
    }

    public sealed record DataObjects(string Type, string Content);
    public sealed record ParseContentResponse(ParseStatus Status, int Count, IReadOnlyCollection<ParsedObject> Data);
    public sealed record ParsedObject(IReadOnlyDictionary<string, object?> Values);
}
