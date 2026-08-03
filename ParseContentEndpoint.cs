using Microsoft.AspNetCore.Mvc.ModelBinding;
using System.Text.Json;

namespace HttpDataParser
{
    public class ParseContentEndpoint
    {
        public sealed record ErrorResponse(ParseStatus Status, string Error);
        private static readonly HashSet<string> AllowedTypes =
        [
            "CSV",
            "INTERNAL_JSON"
        ];
        public static void Map(WebApplication app) => app.MapPost("/api/v1/parse-content", Handle);
        private static IResult Handle(DataObjects request, IParseContentService service)
        {
            try
            {
                var result = service.Parse(request);
                return Results.Ok(result);
            }
            catch(UnsupportedContentTypeException)
            {
                return Results.BadRequest(new ErrorResponse(ParseStatus.Error, $"Unsupported type, must be one of: {string.Join(", ", AllowedTypes)}."));
            }
            catch (ArgumentException ex)
            {
                return Results.BadRequest(new ErrorResponse(ParseStatus.Error, ex.Message));
            }
            catch (JsonException)
            {
                return Results.BadRequest(new ErrorResponse(ParseStatus.Error, "Content is not valid JSON."));
            }
        }
    }
}