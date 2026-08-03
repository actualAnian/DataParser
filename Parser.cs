using Microsoft.AspNetCore.Mvc.ModelBinding;
using System.Text;
using System.Text.Json;

namespace HttpDataParser
{
    public interface IParseContentService
    {
        ParseContentResponse Parse(DataObjects request);
    }

    public class ParseContentService : IParseContentService
    {
        private static readonly Dictionary<string, Func<string, ParseContentResponse>> Parsers =
            new(StringComparer.OrdinalIgnoreCase)
            {
                ["CSV"] = ParseCsv,
                ["INTERNAL_JSON"] = ParseInternalJson
            };
        public ParseContentResponse Parse(DataObjects request)
        {
            if (!Parsers.TryGetValue(request.Type, out var parser))
                throw new UnsupportedContentTypeException(request.Type);

            var decoded = DecodeBase64(request.Content);
            return Parsers[request.Type].Invoke(decoded);
            //return request.Type switch
            //{
            //    "CSV" => ParseCsv(decoded),
            //    "INTERNAL_JSON" => ParseInternalJson(decoded),

            //    _ => throw new ArgumentException($"Unsupported type '{request.Type}'")
            //};
        }

        private static string DecodeBase64(string content)
        {
            if (content is null)
                throw new ArgumentException("Content must not be null.");

            try
            {
                var bytes = Convert.FromBase64String(content);

                return Encoding.UTF8.GetString(bytes);
            }
            catch (FormatException)
            {
                throw new ArgumentException("Content is not valid Base64.");
            }
        }
        private static ParseContentResponse ParseCsv(string text)
        {
            var lines = text.Split('\n', StringSplitOptions.RemoveEmptyEntries);

            if (lines.Length < 2)
                return new ParseContentResponse(ParseStatus.Success, 0, []);

            var headers = lines[0]
                .Split(',')
                .Select(x => x.Trim())
                .ToArray();

            var objects = new List<ParsedObject>();

            foreach (var line in lines.Skip(1))
            {
                var values = line
                    .Split(',')
                    .Select(x => x.Trim())
                    .ToArray();

                var dictionary = new Dictionary<string, object?>();

                for (int i = 0; i < headers.Length; i++)
                {
                    dictionary[headers[i]] =
                        i < values.Length ? values[i] : null;
                }

                objects.Add(new ParsedObject(dictionary));
            }

            return new ParseContentResponse(
                ParseStatus.Success,
                objects.Count,
                objects);
        }


        private static ParseContentResponse ParseInternalJson(string text)
        {
            if (string.IsNullOrWhiteSpace(text))
                return new ParseContentResponse(ParseStatus.Success, 0, []);

            JsonDocument document;
            try
            {
                document = JsonDocument.Parse(text);
            }
            catch (JsonException)
            {
                throw new ArgumentException("Internal JSON content is not valid JSON.");
            }

            using (document)
            {
                if (document.RootElement.ValueKind != JsonValueKind.Array)
                    throw new ArgumentException("Internal JSON must be an array.");

                var objects = new List<ParsedObject>();

                foreach (var element in document.RootElement.EnumerateArray())
                {
                    if (element.ValueKind != JsonValueKind.Object)
                        throw new ArgumentException("Internal JSON array elements must be objects.");

                    var dictionary = JsonSerializer.Deserialize<Dictionary<string, object?>>(element.GetRawText());

                    if (dictionary != null)
                        objects.Add(new ParsedObject(dictionary));
                }

                return new ParseContentResponse(
                    ParseStatus.Success,
                    objects.Count,
                    objects);
            }
        }
    }
}
