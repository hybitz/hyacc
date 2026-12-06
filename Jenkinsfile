pipeline {
  agent none
  options {
    ansiColor('xterm')
    lock(resource: 'global-build-lock')
  }
  environment {
    APP_NAME = 'hyacc'
    KANIKO_OPTIONS = "--cache=${CACHE} --cache-repo=${ECR}/${APP_NAME}/cache --compressed-caching=false --build-arg registry=${ECR}"
    MILESTONE = "v1.0.0"
  }
  stages {
    stage('build') {
      agent { kubernetes { inheritFrom 'kaniko' } }
      steps {
        container('kaniko') {
          sh '/kaniko/executor -f `pwd`/Dockerfile.base -c `pwd` -d=${ECR}/${APP_NAME}/base:latest ${KANIKO_OPTIONS}'
          sh '/kaniko/executor -f `pwd`/Dockerfile.test -c `pwd` -d=${ECR}/${APP_NAME}/test:latest ${KANIKO_OPTIONS}'
        }
      }
    }
    stage('unit') {
      agent {
        kubernetes {
          inheritFrom 'default mysql'
          yaml """
apiVersion: v1
kind: Pod
spec:
  containers:
  - name: app
    image: ${ECR}/${APP_NAME}/test:latest
    imagePullPolicy: Always
    command:
    - cat
    tty: true
    resources:
      requests:
        memory: 256Mi
"""
        }
      }
      environment {
        COVERAGE = 'true'
        FORMAT = 'junit'
        RAILS_ENV = 'test'
      }
      steps {
        container('app') {
          sh "bin/bundler-audit"
          sh "bundle exec rake dad:db:create"
          sh "bundle exec rails db:reset"
          sh "bundle exec rails test"
        }
      }
      post {
        always { publishUnitResult() }
      }
    }
    stage('release') {
      agent { kubernetes { inheritFrom 'kaniko' } }
      environment {
        RELEASE_TAG = "${MILESTONE}-${BUILD_NUMBER}"
      }
      stages {
        stage('tagging') {
          steps {
            container('jnlp') {
              sshagent(credentials: [env.GITHUB_SSH_KEY]) {
                sh "git push origin HEAD:release"
                sh "git tag ${RELEASE_TAG}"
                sh "git push origin ${RELEASE_TAG}"
              }
            }
          }
        }
        stage('artifact') {
          steps {
            container('kaniko') {
              sh '/kaniko/executor -f `pwd`/Dockerfile.app -c `pwd` -d=${ECR}/${APP_NAME}/app:${RELEASE_TAG} ${KANIKO_OPTIONS}'
            }
          }
        }
      }
    }
  }
  post {
    success {
      // 先頭シャードのみキック。次は Jenkinsfile.features の post で user_stories を 1 本キックする。
      build job: 'hyacc-features', wait: false, parameters: [
        string(name: 'FEATURE_SHARD', value: 'features'),
        booleanParam(name: 'CHAIN_NEXT', value: true),
      ]
    }
  }
}

def publishUnitResult() {
  junit 'test/reports/**/*.xml'
  publishHTML(target: [allowMissing: true, alwaysLinkToLastBuild: true, reportDir: 'coverage', reportName: 'Coverage', reportFiles: 'index.html'])
}
