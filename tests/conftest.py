import pytest
from opentelemetry import trace


@pytest.fixture(autouse=True)
def shutdown_tracer_provider():
    yield
    provider = trace.get_tracer_provider()
    if hasattr(provider, "shutdown"):
        provider.shutdown()
