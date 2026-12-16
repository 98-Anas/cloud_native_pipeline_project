#!/usr/bin/env groovy

// Build and tag the image only. pushAndScanECRImage logs in to ECR and pushes it;
// pushing here, before that login, failed.
def call() {
    def image = docker.build("471112706112.dkr.ecr.us-east-1.amazonaws.com/java-app:${env.BUILD_ID}")
    image.tag('latest')
}
