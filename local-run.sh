
if [ "$(docker ps -a -q -f name=prodapp-container)" ]; then
  echo "Stopping and removing existing container..."
  docker stop prodapp-container
  docker rm prodapp-container
fi


docker build -t prod-app-image .


docker run \
    -p 8080:8080 \
    --name prodapp-container \
    prod-app-image