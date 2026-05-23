from dash import Dash, dcc, html, Input, Output, callback
import plotly.express as px
import pandas as pd

app = Dash(__name__)
app.title = "Simple Dash App"

df = pd.DataFrame({
    "Fruit": ["Apples", "Oranges", "Bananas", "Grapes", "Pears"],
    "Amount": [4, 1, 2, 5, 3],
    "City": ["SF", "SF", "SF", "NYC", "NYC"],
})

app.layout = html.Div(
    style={"fontFamily": "system-ui, sans-serif", "maxWidth": "800px", "margin": "2rem auto"},
    children=[
        html.H1("Simple Dash App"),
        html.P("Type a name and pick a city to filter the chart."),
        html.Div(
            style={"display": "flex", "gap": "1rem", "marginBottom": "1rem"},
            children=[
                dcc.Input(id="name-input", type="text", placeholder="Your name", value="friend"),
                dcc.Dropdown(
                    id="city-dropdown",
                    options=[{"label": c, "value": c} for c in ["All", "SF", "NYC"]],
                    value="All",
                    style={"width": "200px"},
                ),
            ],
        ),
        html.H3(id="greeting"),
        dcc.Graph(id="fruit-graph"),
    ],
)


@callback(
    Output("greeting", "children"),
    Output("fruit-graph", "figure"),
    Input("name-input", "value"),
    Input("city-dropdown", "value"),
)
def update(name, city):
    filtered = df if city == "All" else df[df["City"] == city]
    fig = px.bar(filtered, x="Fruit", y="Amount", color="City", barmode="group")
    return f"Hello, {name or 'friend'}!", fig


if __name__ == "__main__":
    app.run(debug=True, host="0.0.0.0", port=8050)
