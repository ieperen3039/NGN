#version 330

layout(location = 0) out vec4 fragColor;

// normal of the vertex
in vec3 mVertexNormal;
// position of the vertex
in vec3 mVertexPosition;
// texture coordinates
in vec2 mTexCoord;
// color transformation
in vec4 mColor;

struct PointLight
{
    vec3 color; // linearized
    vec3 mPosition;
    float intensity;
};

struct DirectionalLight
{
    vec3 color; // linearized
    vec3 mPosition; // direction
    float intensity;
};

struct Material
{
    vec4 diffuse;
    vec4 specular;
    float reflectance;
};

const int MAX_POINT_LIGHTS = 8;
const int MAX_DIRECTIONAL_LIGHTS = 4;

const float ATT_LIN = 0.1;
const float ATT_EXP = 0.01;

const float SCREEN_GAMMA = 2.2; // Assume the monitor is calibrated to the sRGB color space

uniform Material material;
uniform PointLight pointLights[MAX_POINT_LIGHTS];
uniform DirectionalLight directionalLights[MAX_DIRECTIONAL_LIGHTS];

uniform sampler2D texture_sampler;
uniform bool hasTexture;

uniform vec3 ambientLight; // must be linearized and scaled by its intensity
uniform float specularPower;

uniform vec3 cameraPosition;
uniform mat4 viewProjectionMatrix;

// global variables
vec4 diffuse_color;
vec4 specular_color;
vec3 vertex_normal; // normalized

// Blinn-Phong lighting
// calculates the diffuse and specular color component caused by one light
vec3 calcBlinnPhong(vec3 light_color, vec3 eye_position, vec3 light_direction, vec3 normal, float light_intensity) {
    // Diffuse component
    float lambertian = max(dot(normal, light_direction), 0.0);
    vec3 diffuse = diffuse_color.xyz * lambertian;

    float specular_factor = 0.0;
    if (lambertian > 0.0) {
        vec3 view_direction = normalize(eye_position);
        vec3 half_direction = normalize(light_direction + view_direction);
        float specular_angle = max(dot(half_direction, normal), 0.0);
        specular_factor = pow(
                specular_angle,
                max(specularPower * material.reflectance, 1.0)
        );
    }
    vec3 specular = specular_color.xyz * specular_factor;

    return (diffuse + specular) * light_color * light_intensity;
}

// caluclates the color addition caused by a point-light
vec3 calcPointLightComponents(PointLight light) {
    if (light.intensity == 0) return vec3(0, 0, 0);

    vec3 vLightPosition = light.mPosition - mVertexPosition;
    vec3 vEyePosition = cameraPosition - mVertexPosition;

    float distance = length(vLightPosition);
    float attenuation = (1.0 / (1.0 + ATT_LIN * distance + ATT_EXP * distance * distance));

    if (attenuation < (1.0 / 256.0)) {
        return vec3(0, 0, 0);
    } else {
        float attenuatedIntensity = attenuation * light.intensity;
        return calcBlinnPhong(light.color, vEyePosition, normalize(vLightPosition), vertex_normal, attenuatedIntensity);
    }
}

// caluclates the color addition caused by an infinitely far away light, including shadows.
vec3 calcDirectionalLightComponents(DirectionalLight light) {
    if (light.intensity == 0.0){
        return vec3(0, 0, 0);

    } else {
        vec3 nvLightDirection = normalize(light.mPosition);
        vec3 vEyePosition = cameraPosition - mVertexPosition;

        return calcBlinnPhong(light.color, vEyePosition, nvLightDirection, vertex_normal, light.intensity);
    }
}

vec3 toLinear(vec3 c) { return pow(c, vec3(SCREEN_GAMMA)); }
vec3 fromLinear(vec3 c) { return pow(c, vec3(1.0 / SCREEN_GAMMA)); }

void main() {
    vec4 base_color = hasTexture ? texture(texture_sampler, mTexCoord) : mColor * material.diffuse;

    diffuse_color  = vec4(toLinear(base_color.rgb), base_color.a);
    specular_color = vec4(toLinear(material.specular.rgb), material.specular.a);
    vertex_normal = normalize(mVertexNormal);

    // diffuse and specular color accumulator
    vec3 diffuse_specular = vec3(0.0, 0.0, 0.0);

    // Calculate directional light
    for (int i = 0; i < MAX_DIRECTIONAL_LIGHTS; i++) {
        diffuse_specular += calcDirectionalLightComponents(directionalLights[i]);
    }

    // Calculate Point Lights
    for (int i = 0; i < MAX_POINT_LIGHTS; i++) {
        diffuse_specular += calcPointLightComponents(pointLights[i]);
    }

    vec3 fragColorLinear = diffuse_color.rgb * ambientLight + diffuse_specular;
    fragColorLinear = min(fragColorLinear, vec3(1.0));
    // apply gamma correction (assume ambientColor, diffuseColor and specColor
    // have been linearized, i.e. have no gamma correction in them)
    vec3 fragColorGammaCorrected = fromLinear(fragColorLinear);
    // use the gamma corrected color in the fragment
    fragColor = vec4(fragColorGammaCorrected, diffuse_color.w);
}
