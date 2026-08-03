using HttpDataParser;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddOpenApi();
builder.Services.AddScoped<IParseContentService, ParseContentService>();

var app = builder.Build();

if (app.Environment.IsDevelopment())
    app.MapOpenApi();

//app.UseHttpsRedirection();

ParseContentEndpoint.Map(app);


app.Run();